import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart' show Color;

import '../models/pro_player.dart';
import '../repositories/pros_repository.dart';
import 'firebase_services.dart';

/// Pakistan pros. They come from news reports and are not an official PBSA
/// ranking. Followed pros live in the player's private settings.
class FirebaseProsRepository implements ProsRepository {
  FirebaseProsRepository(this._fb);

  final FirebaseServices _fb;

  @override
  Future<List<ProPlayer>> pros() async {
    final snap = await _fb.db.collection('proPlayers').get();
    final list = [
      for (final doc in snap.docs)
        ProPlayer(
          id: doc.id,
          name: (doc.data()['name'] as String?) ?? '',
          city: (doc.data()['city'] as String?) ?? '',
          tag: (doc.data()['tag'] as String?) ?? '',
          color: _color(doc.id, doc.data()['color']),
          bio: (doc.data()['bio'] as String?) ?? '',
          source: (doc.data()['source'] as String?) ?? '',
        ),
    ];
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  Color _color(String id, Object? stored) {
    if (stored is int) return Color(stored);
    return ringColorFor(id);
  }

  @override
  Future<Set<String>> followedIds() async {
    final settings = (await _fb.settingsDoc.get()).data();
    final ids = settings?['followedPros'] as List?;
    return {...?ids?.cast<String>()};
  }

  @override
  Future<void> toggleFollow(String proId) async {
    final followed = await followedIds();
    await _fb.settingsDoc.set({
      'followedPros': followed.contains(proId)
          ? FieldValue.arrayRemove([proId])
          : FieldValue.arrayUnion([proId]),
    }, SetOptions(merge: true));
  }
}
