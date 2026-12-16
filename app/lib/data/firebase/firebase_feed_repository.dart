import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/person.dart';
import '../models/post.dart';
import '../repositories/feed_repository.dart';
import 'firebase_services.dart';

/// The feed. Shows posts from the player, their friends and CueUp.
class FirebaseFeedRepository implements FeedRepository {
  FirebaseFeedRepository(this._fb);

  final FirebaseServices _fb;

  static const _recent = 60;

  /// Firestore allows at most 30 values in a `whereIn`. Stay well under it.
  static const _whereInLimit = 10;

  CollectionReference<Json> get _posts => _fb.db.collection('posts');

  CollectionReference<Json> get _hidden => _fb.meDoc.collection('hidden');

  Future<Set<String>> _friendUids() async {
    final me = _fb.uid;
    final friendships = _fb.db.collection('friendships');
    final asked = await friendships.where('userA', isEqualTo: me).get();
    final received = await friendships.where('userB', isEqualTo: me).get();
    return {
      for (final d in asked.docs)
        if (d.data()['status'] == 'accepted') d.data()['userB'] as String,
      for (final d in received.docs)
        if (d.data()['status'] == 'accepted') d.data()['userA'] as String,
    };
  }

  Future<Post> _post(QueryDocumentSnapshot<Json> doc) async {
    final d = doc.data();
    final shabash = doc.reference.collection('shabash');
    final results = await Future.wait([
      shabash.count().get(),
      shabash.doc(_fb.uid).get(),
      doc.reference.collection('comments').get(),
    ]);
    final likes = (results[0] as AggregateQuerySnapshot).count ?? 0;
    final liked = (results[1] as DocumentSnapshot).exists;
    final comments = (results[2] as QuerySnapshot<Json>).docs.toList()
      ..sort((a, b) {
        final x = asDate(a.data()['createdAt']);
        final y = asDate(b.data()['createdAt']);
        if (x == null || y == null) return 0;
        return x.compareTo(y);
      });

    final opponent = d['opponentId'] as String?;
    return Post(
      id: doc.id,
      authorId: _fb.toAppId((d['authorId'] as String?) ?? Person.cueUpId),
      when: postAge(asDate(d['createdAt'])),
      kind: PostKind.values.firstWhere(
        (k) => k.name == d['kind'],
        orElse: () => PostKind.text,
      ),
      text: (d['text'] as String?) ?? '',
      clubId: d['clubId'] as String?,
      breakValue: (d['breakValue'] as num?)?.toInt() ?? 0,
      opponentId: opponent == null ? null : _fb.toAppId(opponent),
      scoreMine: (d['scoreMine'] as num?)?.toInt() ?? 0,
      scoreTheirs: (d['scoreTheirs'] as num?)?.toInt() ?? 0,
      format: (d['format'] as String?) ?? '',
      highBreak: (d['highBreak'] as num?)?.toInt() ?? 0,
      likes: likes,
      liked: liked,
      comments: [
        for (final c in comments)
          Comment(
            byId: _fb.toAppId((c.data()['byId'] as String?) ?? ''),
            text: (c.data()['text'] as String?) ?? '',
          ),
      ],
    );
  }

  @override
  Future<List<Post>> posts() async {
    final friends = await _friendUids();
    final hidden = (await _hidden.get()).docs.map((d) => d.id).toSet();
    final blocked = (await _fb.meDoc.collection('blocked').get()).docs
        .map((d) => d.id)
        .toSet();
    // The rules only allow reading posts by the player, their friends and
    // CueUp, so ask for exactly those authors. A query for "all posts" would
    // be refused.
    final authors = [
      _fb.uid,
      Person.cueUpId,
      ...friends.where((f) => !blocked.contains(f)),
    ];
    final found = <QueryDocumentSnapshot<Json>>[];
    for (var i = 0; i < authors.length; i += _whereInLimit) {
      final chunk = authors.skip(i).take(_whereInLimit).toList();
      final snap = await _posts
          .where('authorId', whereIn: chunk)
          .orderBy('createdAt', descending: true)
          .limit(_recent)
          .get();
      found.addAll(snap.docs);
    }
    found.sort((a, b) {
      final x = asDate(a.data()['createdAt']);
      final y = asDate(b.data()['createdAt']);
      if (x == null || y == null) return 0;
      return y.compareTo(x);
    });
    final visible = found
        .where((doc) => !hidden.contains(doc.id))
        .take(_recent);
    return Future.wait(visible.map(_post));
  }

  @override
  Future<void> toggleLike(String postId) async {
    final ref = _posts.doc(postId).collection('shabash').doc(_fb.uid);
    if ((await ref.get()).exists) {
      await ref.delete();
    } else {
      await ref.set({'at': FieldValue.serverTimestamp()});
    }
  }

  @override
  Future<void> addComment(String postId, String text) {
    return _posts.doc(postId).collection('comments').add({
      'byId': _fb.uid,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> createPost({
    required PostKind kind,
    required String text,
    int breakValue = 0,
    PostAudience audience = PostAudience.friends,
  }) {
    return _posts.add({
      'authorId': _fb.uid,
      'kind': kind.name,
      'text': text,
      'breakValue': breakValue,
      'audience': audience.name,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> shareResult(String matchId) async {
    final doc = await _fb.db.collection('matches').doc(matchId).get();
    final m = doc.data();
    if (m == null) throw StateError('No such match.');
    final iAmA = m['playerA'] == _fb.uid;
    await _posts.add({
      'authorId': _fb.uid,
      'kind': PostKind.result.name,
      'text': '',
      'opponentId': iAmA ? m['playerB'] : m['playerA'],
      'scoreMine': iAmA ? m['framesA'] : m['framesB'],
      'scoreTheirs': iAmA ? m['framesB'] : m['framesA'],
      'format': m['format'],
      'highBreak': m['highBreak'] ?? 0,
      'clubId': m['clubId'],
      'matchId': matchId,
      'audience': PostAudience.friends.name,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deletePost(String postId) => _posts.doc(postId).delete();

  @override
  Future<void> hidePost(String postId) =>
      _hidden.doc(postId).set({'at': FieldValue.serverTimestamp()});

  @override
  Future<void> report({required String targetId, required String reason}) {
    return _fb.db.collection('reports').add({
      'reporterId': _fb.uid,
      'targetId': targetId == Person.meId ? _fb.uid : targetId,
      'reason': _reasonKey(reason),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

/// Maps the wording on the report sheet to the key the rules accept.
String _reasonKey(String label) => switch (label) {
  'Spam or ads' => 'spam',
  'Abuse or harassment' => 'abuse',
  'Fake score or result' => 'fakeScore',
  'Betting or gambling' => 'betting',
  _ => 'other',
};
