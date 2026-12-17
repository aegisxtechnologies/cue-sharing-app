import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/theme/app_colors.dart';
import '../models/person.dart';
import '../repositories/app_exception.dart';

import 'package:material_ui/material_ui.dart' show Color;

typedef Json = Map<String, dynamic>;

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
  }) : auth = auth ?? FirebaseAuth.instance,
       db = db ?? FirebaseFirestore.instance,
       functions = functions ?? FirebaseFunctions.instance;

  final FirebaseAuth auth;
  final FirebaseFirestore db;
  final FirebaseFunctions functions;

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

  /// A batch that starts with the cooldown stamp the rules ask for.
  ///
  /// Challenges, friend requests, posts, comments and reports are each written
  /// together with a stamp at `users/{me}/limits/{kind}` that names the one
  /// document it is for ([ref]). The rules refuse a new stamp until the
  /// cooldown has passed, which slows spam down. Add the real writes to the
  /// returned batch and send it with [commitPaced].
  WriteBatch pacedBatch(String kind, {required String ref}) {
    final batch = db.batch();
    batch.set(meDoc.collection('limits').doc(kind), {
      'at': FieldValue.serverTimestamp(),
      'ref': ref,
    });
    return batch;
  }

  /// Sends a [pacedBatch]. A refusal almost always means the cooldown has not
  /// passed, so say that.
  Future<void> commitPaced(WriteBatch batch) async {
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const AppException(
          'That did not go through. Wait a few seconds and try again.',
        );
      }
      rethrow;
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
  );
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
