import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../core/theme/app_colors.dart';
import '../models/person.dart';
import '../repositories/app_exception.dart';

import 'package:material_ui/material_ui.dart' show Color;

typedef Json = Map<String, dynamic>;

/// How many of each limited action a player can send per day (UTC). Same
/// numbers as dailyMax() in firebase/firestore.rules.
const Map<String, int> kDailyLimits = {
  'challenge': 30,
  'friendRequest': 40,
  'post': 30,
  'comment': 150,
  'report': 20,
  'join': 10,
  'suggestion': 5,
};

/// The Firebase handles every Firebase repository shares, plus the few helpers
/// they all need.
///
/// The app talks about the signed-in player as [Person.meId]. Firestore talks
/// about the real uid. [toAppId] and [toUid] translate between the two, so no
/// screen ever sees a uid for the signed-in player.
class FirebaseServices {
  FirebaseServices({
    FirebaseAuth? auth,
    FirebaseFirestore? db,
    FirebaseFunctions? functions,
    this.storageOverride,
  }) : auth = auth ?? FirebaseAuth.instance,
       db = db ?? FirebaseFirestore.instance,
       functions = functions ?? FirebaseFunctions.instance;

  final FirebaseAuth auth;
  final FirebaseFirestore db;
  final FirebaseFunctions functions;

  /// For tests. Null uses the default Storage instance.
  final FirebaseStorage? storageOverride;

  /// Profile photos. Created on first use, so the app still starts on a
  /// project that has no Storage bucket yet.
  FirebaseStorage get storage => storageOverride ?? FirebaseStorage.instance;

  /// The signed-in player's uid. Throws when nobody is signed in.
  String get uid {
    final user = auth.currentUser;
    if (user == null) throw StateError('Not signed in.');
    return user.uid;
  }

  String toAppId(String uid) =>
      uid == auth.currentUser?.uid ? Person.meId : uid;

  String toUid(String id) => id == Person.meId ? uid : id;

  DocumentReference<Json> user(String uid) => db.collection('users').doc(uid);

  DocumentReference<Json> get meDoc => user(uid);

  /// Private settings that only the owner can read (prefs, followed pros).
  DocumentReference<Json> get settingsDoc =>
      meDoc.collection('private').doc('settings');

  /// Username claims: `handles/{username}` names the one player who owns it.
  DocumentReference<Json> handleDoc(String handle) =>
      db.collection('handles').doc(handle);

  /// Writes something the rules limit (a challenge, friend request, post,
  /// comment, report, club join or club suggestion) together with its stamp.
  ///
  /// The stamp at `users/{me}/limits/{kind}` names the one document it is for
  /// ([ref]) and counts today's sends (UTC). The rules refuse a new stamp
  /// before the cooldown has passed or past [kDailyLimits]. [writes] adds the
  /// real writes to the batch.
  Future<void> paced(
    String kind, {
    required String ref,
    required void Function(WriteBatch batch) writes,
  }) async {
    final stampRef = meDoc.collection('limits').doc(kind);
    final old = (await stampRef.get()).data();
    final lastAt = asDate(old?['at'])?.toUtc();
    final now = DateTime.now().toUtc();
    final sameDay =
        lastAt != null &&
        lastAt.year == now.year &&
        lastAt.month == now.month &&
        lastAt.day == now.day;
    final soFar = (old?['count'] as num?)?.toInt() ?? 0;
    final limit = kDailyLimits[kind] ?? 0;

    Future<void> send(int count) {
      final batch = db.batch();
      batch.set(stampRef, {
        'at': FieldValue.serverTimestamp(),
        'ref': ref,
        'count': count,
      });
      writes(batch);
      return batch.commit();
    }

    final count = sameDay ? soFar + 1 : 1;
    if (count > limit) {
      throw const AppException(
        'You’ve reached today’s limit for this. Try again tomorrow.',
      );
    }
    try {
      await send(count);
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
      // The phone's clock may disagree with the server about the day. Try the
      // other count once before giving up.
      final other = sameDay ? 1 : soFar + 1;
      if (old != null && other != count && other <= limit) {
        try {
          await send(other);
          return;
        } on FirebaseException catch (e) {
          if (e.code != 'permission-denied') rethrow;
        }
      }
      throw const AppException(
        'That did not go through. Wait a few seconds and try again.',
      );
    }
  }

  /// Calls a Cloud Function. Rating and confirmation changes only happen
  /// there, never in the app.
  Future<void> callFunction(String name, Json data) async {
    await functions.httpsCallable(name).call<Object?>(data);
  }

  /// Friendship documents have one id per pair, whoever asked first.
  String friendshipId(String a, String b) {
    final pair = [a, b]..sort();
    return pair.join('_');
  }
}

const List<Color> _ringColors = [
  AppColors.green,
  AppColors.amber,
  AppColors.coral,
  AppColors.blue,
];

/// A steady avatar ring colour for a uid.
Color ringColorFor(String uid) {
  var hash = 0;
  for (final unit in uid.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return _ringColors[hash % _ringColors.length];
}

/// Builds a [Person] from a `users/{uid}` document.
Person personFromDoc(
  FirebaseServices fb,
  DocumentSnapshot<Json> doc, {
  Relation relation = Relation.none,
}) {
  final d = doc.data() ?? const <String, dynamic>{};
  final isMe = doc.id == fb.auth.currentUser?.uid;
  return Person(
    id: fb.toAppId(doc.id),
    name: (d['name'] as String?) ?? '',
    handle: (d['handle'] as String?) ?? '',
    city: (d['city'] as String?) ?? '',
    rating: (d['rating'] as num?)?.toInt() ?? 1200,
    color: ringColorFor(doc.id),
    relation: isMe ? Relation.me : relation,
    photoUrl: d['photoUrl'] as String?,
  );
}

/// The image type of [bytes] from its first bytes, or null when it is not a
/// JPEG, PNG or WebP (the only types storage.rules accepts).
({String mime, String ext})? imageTypeOf(List<int> bytes) {
  bool starts(List<int> sig, [int at = 0]) {
    if (bytes.length < at + sig.length) return false;
    for (var i = 0; i < sig.length; i++) {
      if (bytes[at + i] != sig[i]) return false;
    }
    return true;
  }

  if (starts([0xFF, 0xD8, 0xFF])) return (mime: 'image/jpeg', ext: 'jpg');
  if (starts([0x89, 0x50, 0x4E, 0x47])) return (mime: 'image/png', ext: 'png');
  if (starts([0x52, 0x49, 0x46, 0x46]) && starts([0x57, 0x45, 0x42, 0x50], 8)) {
    return (mime: 'image/webp', ext: 'webp');
  }
  return null;
}

/// The system account that posts announcements. It has no Firestore user.
const Person cueUpPerson = Person(
  id: Person.cueUpId,
  name: 'CueUp',
  handle: 'cueup',
  city: '',
  rating: 0,
  color: AppColors.green,
);

DateTime? asDate(Object? value) => value is Timestamp ? value.toDate() : null;

/// "Just now", "5m", "3h", "Yesterday", "4d", for feed posts.
String postAge(DateTime? at, [DateTime? now]) {
  if (at == null) return 'Just now';
  final diff = (now ?? DateTime.now()).difference(at);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 30) return '${diff.inDays}d';
  return '${diff.inDays ~/ 30}mo';
}

/// "Just now", "3 days ago", "2 weeks ago", for matches and notifications.
String ageText(DateTime? at, [DateTime? now]) {
  if (at == null) return 'Just now';
  final diff = (now ?? DateTime.now()).difference(at);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes} min ago';
  }
  if (diff.inHours < 24) {
    return diff.inHours == 1 ? '1 hour ago' : '${diff.inHours} hours ago';
  }
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 14) return '${diff.inDays} days ago';
  if (diff.inDays < 60) return '${diff.inDays ~/ 7} weeks ago';
  return '${diff.inDays ~/ 30} months ago';
}
