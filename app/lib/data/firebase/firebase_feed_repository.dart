import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/person.dart';
import '../models/post.dart';
import '../repositories/feed_repository.dart';
import 'firebase_services.dart';

/// The feed. Shows posts from the player, their friends and CueUp.
class FirebaseFeedRepository implements FeedRepository {
  FirebaseFeedRepository(this._fb);

  final FirebaseServices _fb;

  /// Posts shown in the feed. Each costs a few reads (the Shabash count,
  /// whether the player gave Shabash, the comment count), so keep it modest.
  static const _recent = 20;

  /// Comments shown on one post.
  static const _maxComments = 200;

  /// Firestore allows at most 30 values in a `whereIn`. Stay well under it.
  static const _whereInLimit = 10;

  /// A "My clubs" post is copied to at most this many of the author's clubs.
  static const _maxClubCopies = 3;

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

  /// Clubs the player belongs to: one query over every club's member list,
  /// so it costs one read per club joined, not one per club.
  Future<List<String>> _myClubIds() async {
    final mine = await _fb.db
        .collectionGroup('members')
        .where('uid', isEqualTo: _fb.uid)
        .get();
    return [
      for (final m in mine.docs)
        if (m.reference.parent.parent case final club?) club.id,
    ];
  }

  Future<Post> _post(QueryDocumentSnapshot<Json> doc) async {
    final d = doc.data();
    final shabash = doc.reference.collection('shabash');
    // Counts are aggregate queries: one read each, however many there are.
    final results = await Future.wait([
      shabash.count().get(),
      shabash.doc(_fb.uid).get(),
      doc.reference.collection('comments').count().get(),
    ]);
    final likes = (results[0] as AggregateQuerySnapshot).count ?? 0;
    final liked = (results[1] as DocumentSnapshot).exists;
    final commentTotal = (results[2] as AggregateQuerySnapshot).count ?? 0;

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
      commentTotal: commentTotal,
    );
  }

  @override
  Future<List<Comment>> comments(String postId) async {
    final snap = await _posts
        .doc(postId)
        .collection('comments')
        .orderBy('createdAt')
        .limit(_maxComments)
        .get();
    return [
      for (final c in snap.docs)
        Comment(
          byId: _fb.toAppId((c.data()['byId'] as String?) ?? ''),
          text: (c.data()['text'] as String?) ?? '',
        ),
    ];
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
    List<List<String>> chunks(List<String> ids) => [
      for (var i = 0; i < ids.length; i += _whereInLimit)
        ids.skip(i).take(_whereInLimit).toList(),
    ];
    // Posts made for "My clubs" by players who are not friends. The query
    // names the audience and the clubs so the rules can prove it is allowed.
    final myClubs = await _myClubIds();
    // The queries run side by side.
    final snaps = await Future.wait([
      for (final chunk in chunks(authors))
        _posts
            .where('authorId', whereIn: chunk)
            .orderBy('createdAt', descending: true)
            .limit(_recent)
            .get(),
      for (final chunk in chunks(myClubs))
        _posts
            .where('audience', isEqualTo: PostAudience.clubs.name)
            .where('clubId', whereIn: chunk)
            .orderBy('createdAt', descending: true)
            .limit(_recent)
            .get(),
    ]);
    final found = [
      for (final snap in snaps)
        for (final d in snap.docs)
          if (!blocked.contains(d.data()['authorId'])) d,
    ];
    found.sort((a, b) {
      final x = asDate(a.data()['createdAt']);
      final y = asDate(b.data()['createdAt']);
      if (x == null || y == null) return 0;
      return y.compareTo(x);
    });
    // A "My clubs" post is saved once per club. Show it once, and keep it
    // hidden if any copy was hidden. A post seen twice (as a friend's post and
    // as a club post) is also shown once.
    String keyOf(QueryDocumentSnapshot<Json> doc) =>
        (doc.data()['groupId'] as String?) ?? doc.id;
    final hiddenGroups = {
      for (final doc in found)
        if (hidden.contains(doc.id)) keyOf(doc),
    };
    final seen = <String>{};
    final visible = [
      for (final doc in found)
        if (!hiddenGroups.contains(keyOf(doc)) && seen.add(keyOf(doc))) doc,
    ].take(_recent);
    return Future.wait(visible.map(_post));
  }

  @override
  Future<void> toggleLike(String postId) async {
    final ref = _posts.doc(postId).collection('shabash').doc(_fb.uid);
    if ((await ref.get()).exists) {
      await ref.delete();
    } else {
      // `by` lets account deletion find it (see deleteAccount).
      await ref.set({'at': FieldValue.serverTimestamp(), 'by': _fb.uid});
    }
  }

  @override
  Future<void> addComment(String postId, String text) {
    final ref = _posts.doc(postId).collection('comments').doc();
    return _fb.paced(
      'comment',
      ref: ref.id,
      writes: (batch) => batch.set(ref, {
        'byId': _fb.uid,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  @override
  Future<void> createPost({
    required PostKind kind,
    required String text,
    int breakValue = 0,
    PostAudience audience = PostAudience.friends,
  }) async {
    Json body(PostAudience a) => {
      'authorId': _fb.uid,
      'kind': kind.name,
      'text': text,
      'breakValue': breakValue,
      'audience': a.name,
      'createdAt': FieldValue.serverTimestamp(),
    };

    // Every post goes out with a cooldown stamp. The stamp names the post's id
    // (see firestore.rules): one id for a friends post, or <id>_0, <id>_1 and
    // <id>_2 for the copies of a "My clubs" post.
    final id = _posts.doc().id;

    if (audience == PostAudience.clubs) {
      // One copy per club (at most 3), so the rules and feed queries can
      // check each club on its own. They share a groupId so the feed shows the
      // post once.
      final clubs = (await _myClubIds()).take(_maxClubCopies).toList();
      if (clubs.isNotEmpty) {
        await _fb.paced(
          'post',
          ref: id,
          writes: (batch) {
            for (var i = 0; i < clubs.length; i++) {
              batch.set(_posts.doc('${id}_$i'), {
                ...body(PostAudience.clubs),
                'clubId': clubs[i],
                'groupId': id,
              });
            }
          },
        );
        return;
      }
      // Not in any club yet: the post goes to friends only.
    }
    await _fb.paced(
      'post',
      ref: id,
      writes: (batch) => batch.set(_posts.doc(id), body(PostAudience.friends)),
    );
  }

  @override
  Future<void> shareResult(String matchId) async {
    final doc = await _fb.db.collection('matches').doc(matchId).get();
    final m = doc.data();
    if (m == null) throw StateError('No such match.');
    final iAmA = m['playerA'] == _fb.uid;
    final ref = _posts.doc();
    await _fb.paced(
      'post',
      ref: ref.id,
      writes: (batch) => batch.set(ref, {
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
      }),
    );
  }

  @override
  Future<void> deletePost(String postId) => _posts.doc(postId).delete();

  @override
  Future<void> hidePost(String postId) =>
      _hidden.doc(postId).set({'at': FieldValue.serverTimestamp()});

  @override
  Future<void> report({required String targetId, required String reason}) {
    final ref = _fb.db.collection('reports').doc();
    return _fb.paced(
      'report',
      ref: ref.id,
      writes: (batch) => batch.set(ref, {
        'reporterId': _fb.uid,
        'targetId': targetId == Person.meId ? _fb.uid : targetId,
        'reason': _reasonKey(reason),
        'createdAt': FieldValue.serverTimestamp(),
      }),
    );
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
