import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/moderation.dart';
import '../repositories/moderation_repository.dart';
import 'firebase_services.dart';

/// Moderation on Firestore. What a moderator may do is set in
/// firestore.rules (`isAdmin()`); this class only reads and writes.
class FirebaseModerationRepository implements ModerationRepository {
  FirebaseModerationRepository(this._fb);

  final FirebaseServices _fb;

  FirebaseFirestore get _db => _fb.db;

  /// Report keys back to the wording on the report sheet.
  static const _reasonLabels = {
    'spam': 'Spam or ads',
    'abuse': 'Abuse or harassment',
    'fakeScore': 'Fake score or result',
    'betting': 'Betting or gambling',
    'other': 'Something else',
  };

  final Map<String, String> _names = {};

  Future<String> _nameOf(Object? uid) async {
    if (uid is! String || uid.isEmpty) return 'Unknown player';
    final known = _names[uid];
    if (known != null) return known;
    final doc = await _db.collection('users').doc(uid).get();
    final name = (doc.data()?['name'] as String?) ?? 'Deleted player';
    return _names[uid] = name;
  }

  @override
  Future<bool> isModerator() async {
    if (_fb.auth.currentUser == null) return false;
    try {
      return (await _db.collection('admins').doc(_fb.uid).get()).exists;
    } on FirebaseException {
      return false;
    }
  }

  @override
  Future<List<ModerationReport>> openReports() async {
    final snap = await _db
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .get();
    final open = snap.docs.where((d) => d.data()['status'] != 'resolved');
    return Future.wait(
      open.map((doc) async {
        final d = doc.data();
        final targetId = (d['targetId'] as String?) ?? '';
        // A report names a post or a player.
        var isPost = false;
        var text = 'Removed';
        if (targetId.isNotEmpty) {
          final post = await _db.collection('posts').doc(targetId).get();
          if (post.exists) {
            isPost = true;
            final t = (post.data()?['text'] as String?) ?? '';
            final by = await _nameOf(post.data()?['authorId']);
            text = t.isEmpty ? 'A result shared by $by' : '$by: “$t”';
          } else {
            final user = await _db.collection('users').doc(targetId).get();
            if (user.exists) {
              text =
                  'Player: ${user.data()?['name'] ?? ''} '
                  '(@${user.data()?['handle'] ?? ''})';
            }
          }
        }
        return ModerationReport(
          id: doc.id,
          reason: _reasonLabels[d['reason']] ?? 'Something else',
          targetId: targetId,
          targetIsPost: isPost,
          targetText: text,
          reporterName: await _nameOf(d['reporterId']),
          when: ageText(asDate(d['createdAt'])),
        );
      }),
    );
  }

  @override
  Future<void> resolveReport(String reportId) =>
      _db.collection('reports').doc(reportId).update({
        'status': 'resolved',
        'resolvedBy': _fb.uid,
        'resolvedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> removePost(String postId) async {
    final post = _db.collection('posts').doc(postId);
    // Comments go first: once the post is gone, the comment rules cannot
    // read it any more.
    for (final c in (await post.collection('comments').get()).docs) {
      await c.reference.delete();
    }
    await post.delete();
  }

  @override
  Future<List<ModerationDispute>> disputes() async {
    final snap = await _db.collection('disputes').limit(100).get();
    final list = await Future.wait(
      snap.docs.map((doc) async {
        final d = doc.data();
        final m = (d['match'] as Map?) ?? const {};
        final enteredBy = m['enteredBy'];
        final aEntered = enteredBy == m['playerA'];
        final mine = aEntered ? m['framesA'] : m['framesB'];
        final theirs = aEntered ? m['framesB'] : m['framesA'];
        return (
          at: asDate(d['at']),
          item: ModerationDispute(
            id: doc.id,
            reason: (d['reason'] as String?) ?? 'No reason given',
            disputedByName: await _nameOf(d['disputedBy']),
            enteredByName: await _nameOf(enteredBy),
            score: '${mine ?? '?'}–${theirs ?? '?'}',
            when: ageText(asDate(d['at'])),
          ),
        );
      }),
    );
    list.sort((a, b) => (b.at ?? DateTime(0)).compareTo(a.at ?? DateTime(0)));
    return [for (final x in list) x.item];
  }

  @override
  Future<void> closeDispute(String disputeId) =>
      _db.collection('disputes').doc(disputeId).delete();

  @override
  Future<List<ClubSuggestion>> clubSuggestions() async {
    final snap = await _db.collection('clubSuggestions').limit(100).get();
    return Future.wait(
      snap.docs.map((doc) async {
        final d = doc.data();
        return ClubSuggestion(
          id: doc.id,
          name: (d['name'] as String?) ?? '',
          area: (d['area'] as String?) ?? '',
          city: (d['city'] as String?) ?? '',
          ownerPhone: (d['ownerPhone'] as String?) ?? '',
          suggestedByName: await _nameOf(d['suggestedBy']),
          when: ageText(asDate(d['createdAt'])),
        );
      }),
    );
  }

  /// Tables and opening hours are not asked for in the suggestion. Fill them
  /// in later in the Firebase console.
  @override
  Future<void> approveSuggestion(ClubSuggestion s) async {
    final batch = _db.batch();
    batch.set(_db.collection('clubs').doc(), {
      'name': s.name,
      'area': s.area,
      'city': s.city,
      'tables': 0,
      'hours': '',
      'about': '',
    });
    batch.delete(_db.collection('clubSuggestions').doc(s.id));
    await batch.commit();
  }

  @override
  Future<void> dismissSuggestion(String suggestionId) =>
      _db.collection('clubSuggestions').doc(suggestionId).delete();
}
