import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/person.dart';
import '../repositories/friends_repository.dart';
import 'firebase_services.dart';

/// Friends, requests and blocking.
///
/// A friendship is one document per pair. `userA` asked, `userB` was asked.
/// A phone number is never read or returned here.
class FirebaseFriendsRepository implements FriendsRepository {
  FirebaseFriendsRepository(this._fb);

  final FirebaseServices _fb;

  CollectionReference<Json> get _friendships =>
      _fb.db.collection('friendships');

  CollectionReference<Json> get _blocked => _fb.meDoc.collection('blocked');

  /// How the signed-in player relates to everyone they have a link with.
  Future<Map<String, Relation>> _relations() async {
    final me = _fb.uid;
    final asked = await _friendships.where('userA', isEqualTo: me).get();
    final received = await _friendships.where('userB', isEqualTo: me).get();
    final blocked = await _blocked.get();
    final out = <String, Relation>{};
    for (final doc in asked.docs) {
      final other = doc.data()['userB'] as String;
      out[other] = doc.data()['status'] == 'accepted'
          ? Relation.friend
          : Relation.requested;
    }
    for (final doc in received.docs) {
      final other = doc.data()['userA'] as String;
      out[other] = doc.data()['status'] == 'accepted'
          ? Relation.friend
          : Relation.incoming;
    }
    for (final doc in blocked.docs) {
      out[doc.id] = Relation.blocked;
    }
    return out;
  }

  Future<List<Person>> _people(
    Iterable<String> uids,
    Map<String, Relation> relations,
  ) async {
    final docs = await Future.wait(uids.map((u) => _fb.user(u).get()));
    return [
      for (final d in docs)
        if (d.exists)
          personFromDoc(_fb, d, relation: relations[d.id] ?? Relation.none),
    ];
  }

  List<Person> _byName(List<Person> people) =>
      people..sort((a, b) => a.name.compareTo(b.name));

  @override
  Future<Person?> person(String id) async {
    if (id == Person.cueUpId) return cueUpPerson;
    final uid = _fb.toUid(id);
    final doc = await _fb.user(uid).get();
    if (!doc.exists) return null;
    final relations = uid == _fb.uid
        ? <String, Relation>{}
        : await _relations();
    return personFromDoc(_fb, doc, relation: relations[uid] ?? Relation.none);
  }

  @override
  Future<List<Person>> friends() async {
    final relations = await _relations();
    final ids = relations.entries
        .where((e) => e.value == Relation.friend)
        .map((e) => e.key);
    return _byName(await _people(ids, relations));
  }

  @override
  Future<List<Person>> search(String query) async {
    final q = query.trim().toLowerCase().replaceFirst('@', '');
    if (q.isEmpty) return const [];
    final byHandle = await _fb.db
        .collection('users')
        .where('handle', isGreaterThanOrEqualTo: q)
        .where('handle', isLessThan: '$q')
        .limit(20)
        .get();
    final byName = await _fb.db
        .collection('users')
        .where('nameLower', isGreaterThanOrEqualTo: q)
        .where('nameLower', isLessThan: '$q')
        .limit(20)
        .get();
    final relations = await _relations();
    final seen = <String>{};
    final found = <Person>[];
    for (final doc in [...byHandle.docs, ...byName.docs]) {
      if (!seen.add(doc.id) || doc.id == _fb.uid) continue;
      final relation = relations[doc.id] ?? Relation.none;
      if (relation == Relation.friend || relation == Relation.blocked) {
        continue;
      }
      found.add(personFromDoc(_fb, doc, relation: relation));
    }
    return found;
  }

  @override
  Future<List<Person>> suggestions() async {
    final top = await _fb.db
        .collection('users')
        .orderBy('rating', descending: true)
        .limit(15)
        .get();
    final relations = await _relations();
    return [
      for (final doc in top.docs)
        if (doc.id != _fb.uid &&
            !{Relation.friend, Relation.blocked}.contains(relations[doc.id]))
          personFromDoc(_fb, doc, relation: relations[doc.id] ?? Relation.none),
    ].take(10).toList();
  }

  @override
  Future<List<Person>> incomingRequests() async {
    final relations = await _relations();
    final ids = relations.entries
        .where((e) => e.value == Relation.incoming)
        .map((e) => e.key);
    return _people(ids, relations);
  }

  @override
  Future<List<Person>> blocked() async {
    final snap = await _blocked.get();
    return _people(snap.docs.map((d) => d.id), {
      for (final d in snap.docs) d.id: Relation.blocked,
    });
  }

  @override
  Future<void> sendRequest(String personId) async {
    final other = _fb.toUid(personId);
    final id = _fb.friendshipId(_fb.uid, other);
    await _fb.paced(
      'friendRequest',
      ref: id,
      writes: (batch) => batch.set(_friendships.doc(id), {
        'userA': _fb.uid,
        'userB': other,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  @override
  Future<void> acceptRequest(String personId) {
    final other = _fb.toUid(personId);
    return _friendships.doc(_fb.friendshipId(_fb.uid, other)).update({
      'status': 'accepted',
    });
  }

  @override
  Future<void> declineRequest(String personId) => removeFriend(personId);

  @override
  Future<void> removeFriend(String personId) {
    final other = _fb.toUid(personId);
    return _friendships.doc(_fb.friendshipId(_fb.uid, other)).delete();
  }

  @override
  Future<void> block(String personId) async {
    final other = _fb.toUid(personId);
    await _blocked.doc(other).set({'at': FieldValue.serverTimestamp()});
    // (The `at` stamp must be the server's time: see firestore.rules.)
    // Blocking also ends the friendship or a pending request. When there is
    // none, the rules cannot read the missing document and refuse the delete.
    // That is fine: there was nothing to remove.
    try {
      await _friendships.doc(_fb.friendshipId(_fb.uid, other)).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
    }
  }

  @override
  Future<void> unblock(String personId) =>
      _blocked.doc(_fb.toUid(personId)).delete();
}
