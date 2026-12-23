import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/club.dart';
import '../repositories/clubs_repository.dart';
import 'firebase_services.dart';

/// Clubs are added by staff. Players join and leave, and suggest new ones.
class FirebaseClubsRepository implements ClubsRepository {
  FirebaseClubsRepository(this._fb);

  final FirebaseServices _fb;

  @override
  Future<List<Club>> clubs() async {
    final snap = await _fb.db.collection('clubs').get();
    final me = _fb.uid;
    final clubs = await Future.wait(
      snap.docs.map((doc) async {
        final members = await doc.reference.collection('members').get();
        final ids = members.docs.map((m) => m.id).toList();
        final d = doc.data();
        return Club(
          id: doc.id,
          name: (d['name'] as String?) ?? '',
          area: (d['area'] as String?) ?? '',
          city: (d['city'] as String?) ?? '',
          tables: (d['tables'] as num?)?.toInt() ?? 0,
          hours: (d['hours'] as String?) ?? '',
          about: (d['about'] as String?) ?? '',
          members: ids.where((id) => id != me).length,
          joined: ids.contains(me),
          memberIds: [for (final id in ids) _fb.toAppId(id)],
        );
      }),
    );
    clubs.sort((a, b) => a.name.compareTo(b.name));
    return clubs;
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
