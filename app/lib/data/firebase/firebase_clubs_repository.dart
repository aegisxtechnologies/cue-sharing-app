import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/club.dart';
import '../repositories/clubs_repository.dart';
import 'firebase_services.dart';

/// Clubs are added by staff. Players join and leave, and suggest new ones.
class FirebaseClubsRepository implements ClubsRepository {
  FirebaseClubsRepository(this._fb);

  final FirebaseServices _fb;

  /// Firestore allows at most 30 values in a `whereIn`.
  static const _whereInLimit = 30;

  @override
  Future<List<Club>> clubs() async {
    // The clubs, and the ones the player joined (one query over every club's
    // member list). Member numbers are counts: one read per club, however
    // many members it has.
    final results = await Future.wait([
      _fb.db.collection('clubs').get(),
      _fb.db.collectionGroup('members').where('uid', isEqualTo: _fb.uid).get(),
    ]);
    final joinedIds = {
      for (final m in results[1].docs) ?m.reference.parent.parent?.id,
    };
    final clubs = await Future.wait(
      results[0].docs.map((doc) async {
        final count = await doc.reference.collection('members').count().get();
        final joined = joinedIds.contains(doc.id);
        final d = doc.data();
        return Club(
          id: doc.id,
          name: (d['name'] as String?) ?? '',
          area: (d['area'] as String?) ?? '',
          city: (d['city'] as String?) ?? '',
          tables: (d['tables'] as num?)?.toInt() ?? 0,
          hours: (d['hours'] as String?) ?? '',
          about: (d['about'] as String?) ?? '',
          members: (count.count ?? 0) - (joined ? 1 : 0),
          joined: joined,
        );
      }),
    );
    clubs.sort((a, b) => a.name.compareTo(b.name));
    return clubs;
  }

  @override
  Future<List<String>> membersAmong(String clubId, List<String> ids) async {
    final members = _fb.db
        .collection('clubs')
        .doc(clubId)
        .collection('members');
    final uids = [for (final id in ids) _fb.toUid(id)];
    final snaps = await Future.wait([
      for (var i = 0; i < uids.length; i += _whereInLimit)
        members
            .where(
              FieldPath.documentId,
              whereIn: uids.skip(i).take(_whereInLimit).toList(),
            )
            .get(),
    ]);
    return [
      for (final snap in snaps)
        for (final m in snap.docs) _fb.toAppId(m.id),
    ];
  }

  @override
  Future<void> toggleJoin(String clubId) async {
    final ref = _fb.db
        .collection('clubs')
        .doc(clubId)
        .collection('members')
        .doc(_fb.uid);
    if ((await ref.get()).exists) {
      await ref.delete();
    } else {
      // Joins are limited per day (see firestore.rules).
      await _fb.paced(
        'join',
        ref: clubId,
        // `uid` lets account deletion find it (see deleteAccount).
        writes: (batch) => batch.set(ref, {
          'at': FieldValue.serverTimestamp(),
          'uid': _fb.uid,
        }),
      );
    }
  }

  @override
  Future<void> suggest({
    required String name,
    required String area,
    required String city,
    String ownerPhone = '',
  }) {
    // The owner's phone number goes to staff only. Nothing in the app reads
    // this collection back.
    final doc = _fb.db.collection('clubSuggestions').doc();
    return _fb.paced(
      'suggestion',
      ref: doc.id,
      writes: (batch) => batch.set(doc, {
        'suggestedBy': _fb.uid,
        'name': name,
        'area': area,
        'city': city,
        'ownerPhone': ownerPhone,
        'createdAt': FieldValue.serverTimestamp(),
      }),
    );
  }
}
