import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:firebase_storage/firebase_storage.dart';

import '../models/app_notification.dart';
import '../models/person.dart';
import '../repositories/app_exception.dart';
import '../repositories/profile_repository.dart';
import 'firebase_services.dart';

/// The signed-in player's profile, notifications and settings.
///
/// A new profile gets the selected starting rating. Only Cloud Functions
/// can change it once the profile exists.
class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository(this._fb);

  final FirebaseServices _fb;

  CollectionReference<Json> get _notifications =>
      _fb.meDoc.collection('notifications');

  @override
  Future<Person> me() async {
    final doc = await _fb.meDoc.get();
    return personFromDoc(_fb, doc);
  }

  /// Uploads to `avatars/{uid}/avatar.<ext>` (see storage.rules) and saves
  /// the download link on the profile.
  @override
  Future<void> setPhoto(Uint8List bytes) async {
    final type = imageTypeOf(bytes);
    if (type == null) {
      throw const AppException('Use a JPEG, PNG or WebP photo.');
    }
    if (bytes.length >= 2 * 1024 * 1024) {
      throw const AppException('That photo is too big. Pick a smaller one.');
    }
    try {
      final ref = _fb.storage.ref('avatars/${_fb.uid}/avatar.${type.ext}');
      await ref.putData(bytes, SettableMetadata(contentType: type.mime));
      final url = await ref.getDownloadURL();
      await _fb.meDoc.update({'photoUrl': url});
    } on FirebaseException {
      throw const AppException('Could not save the photo. Try again.');
    }
  }

  @override
  Future<bool> isUsernameFree(String handle) async {
    final snap = await _fb.handleDoc(handle.trim().toLowerCase()).get();
    return !snap.exists || snap.data()?['uid'] == _fb.uid;
  }

  /// Saves the profile together with its username. A username is a document
  /// at `handles/{username}` that names its owner, so two players cannot
  /// share one. The profile and the claim go in one batch, and the rules check
  /// them as a pair.
  @override
  Future<Person> updateMe({
    String? name,
    String? handle,
    String? city,
    StartingRating? startingRating,
  }) async {
    final doc = await _fb.meDoc.get();
    final batch = _fb.db.batch();
    final newHandle = handle?.trim().toLowerCase();

    if (!doc.exists) {
      if (startingRating == null) {
        throw const AppException('Choose your starting rating.');
      }
      final cleanName = (name ?? '').trim();
      final cleanHandle = newHandle ?? '';
      batch.set(_fb.meDoc, {
        'name': cleanName,
        'nameLower': cleanName.toLowerCase(),
        'handle': cleanHandle,
        'city': city ?? '',
        'rating': startingRating.elo,
        'wins': 0,
        'losses': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(_fb.handleDoc(cleanHandle), {'uid': _fb.uid});
    } else {
      final changes = <String, Object?>{
        if (name != null) 'name': name.trim(),
        if (name != null) 'nameLower': name.trim().toLowerCase(),
        'handle': ?newHandle,
        'city': ?city,
      };
      if (changes.isNotEmpty) batch.update(_fb.meDoc, changes);
      if (newHandle != null) {
        // Claiming the username you already have is allowed. It also claims
        // one that an older profile never had a document for.
        batch.set(_fb.handleDoc(newHandle), {'uid': _fb.uid});
        final old = (doc.data()?['handle'] as String?) ?? '';
        if (old.isNotEmpty && old != newHandle) {
          // Let go of the old one, if it was really claimed by this player.
          final oldDoc = await _fb.handleDoc(old).get();
          if (oldDoc.exists && oldDoc.data()?['uid'] == _fb.uid) {
            batch.delete(oldDoc.reference);
          }
        }
      }
    }

    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const AppException(
          'That username is not available. Try another.',
        );
      }
      rethrow;
    }
    return me();
  }

  /// Notifications shown in the list. Older ones are kept but not read.
  static const _recentNotifications = 50;

  @override
  Future<List<AppNotification>> notifications() async {
    final snap = await _notifications
        .orderBy('createdAt', descending: true)
        .limit(_recentNotifications)
        .get();
    return [
      for (final doc in snap.docs)
        AppNotification(
          id: doc.id,
          kind: _enumByName(
            NotificationKind.values,
            doc.data()['kind'],
            NotificationKind.club,
          ),
          actor: (doc.data()['actorName'] as String?) ?? '',
          text: (doc.data()['text'] as String?) ?? '',
          when: ageText(asDate(doc.data()['createdAt'])),
          target: _enumByName(
            NotificationTarget.values,
            doc.data()['target'],
            NotificationTarget.feed,
          ),
          targetId: doc.data()['targetId'] as String?,
          unread: doc.data()['read'] != true,
        ),
    ];
  }

  /// Listens to the newest notification only: one read when the listener
  /// starts and one per new notification. Follows sign-in and sign-out.
  @override
  Stream<NotificationKind> newNotifications() {
    late final StreamController<NotificationKind> out;
    StreamSubscription<User?>? users;
    StreamSubscription<QuerySnapshot<Json>>? newest;

    void follow(User? user) {
      newest?.cancel();
      newest = null;
      if (user == null) return;
      String? last;
      var started = false;
      newest = _fb
          .user(user.uid)
          .collection('notifications')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .snapshots()
          .listen(
            (snap) {
              // The first answer from the server is what was already there.
              if (snap.metadata.isFromCache) return;
              final top = snap.docs.firstOrNull;
              if (started && top != null && top.id != last) {
                out.add(
                  _enumByName(
                    NotificationKind.values,
                    top.data()['kind'],
                    NotificationKind.club,
                  ),
                );
              }
              started = true;
              last = top?.id;
            },
            // Signing out ends the listener with an error. The next sign-in
            // starts a new one.
            onError: (Object _) {},
          );
    }

    out = StreamController<NotificationKind>(
      onListen: () => users = _fb.auth.authStateChanges().listen(follow),
      onCancel: () async {
        await newest?.cancel();
        await users?.cancel();
      },
    );
    return out.stream;
  }

  @override
  Future<void> markNotificationRead(String id) =>
      _notifications.doc(id).update({'read': true});

  @override
  Future<void> markAllNotificationsRead() async {
    final unread = await _notifications.where('read', isEqualTo: false).get();
    final batch = _fb.db.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'read': true});
    }
    await batch.commit();
  }

  Future<Json> _settings() async =>
      (await _fb.settingsDoc.get()).data() ?? <String, dynamic>{};

  @override
  Future<NotificationPrefs> notificationPrefs() async {
    final prefs = (await _settings())['notifications'] as Map? ?? const {};
    const defaults = NotificationPrefs();
    return NotificationPrefs(
      challenges: prefs['challenges'] as bool? ?? defaults.challenges,
      results: prefs['results'] as bool? ?? defaults.results,
      friends: prefs['friends'] as bool? ?? defaults.friends,
      shabash: prefs['shabash'] as bool? ?? defaults.shabash,
    );
  }

  @override
  Future<void> setNotificationPrefs(NotificationPrefs prefs) {
    return _fb.settingsDoc.set({
      'notifications': {
        'challenges': prefs.challenges,
        'results': prefs.results,
        'friends': prefs.friends,
        'shabash': prefs.shabash,
      },
    }, SetOptions(merge: true));
  }

  @override
  Future<ChallengeAudience> challengeAudience() async {
    return _enumByName(
      ChallengeAudience.values,
      (await _settings())['challengeAudience'],
      ChallengeAudience.friends,
    );
  }

  @override
  Future<void> setChallengeAudience(ChallengeAudience audience) {
    return _fb.settingsDoc.set({
      'challengeAudience': audience.name,
    }, SetOptions(merge: true));
  }
}

T _enumByName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}
