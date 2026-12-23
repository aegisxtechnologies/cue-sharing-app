import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/challenge.dart';
import '../models/match_record.dart';
import '../repositories/play_repository.dart';
import 'firebase_services.dart';

/// Challenges and results.
///
/// The player who enters a score creates the match as `awaitingConfirm`.
/// Only the Cloud Functions `confirmMatch` and `disputeMatch` can settle it,
/// and only `confirmMatch` moves a rating. This class never computes one.
class FirebasePlayRepository implements PlayRepository {
  FirebasePlayRepository(this._fb);

  final FirebaseServices _fb;

  CollectionReference<Json> get _challenges => _fb.db.collection('challenges');

  CollectionReference<Json> get _matches => _fb.db.collection('matches');

  static const _open = ['pending', 'accepted'];

  Challenge _challenge(QueryDocumentSnapshot<Json> doc) {
    final d = doc.data();
    final outgoing = d['fromId'] == _fb.uid;
    final other = (outgoing ? d['toId'] : d['fromId']) as String;
    return Challenge(
      id: doc.id,
      opponentId: _fb.toAppId(other),
      direction: outgoing
          ? ChallengeDirection.outgoing
          : ChallengeDirection.incoming,
      status: d['status'] == 'accepted'
          ? ChallengeStatus.accepted
          : ChallengeStatus.pending,
      format: (d['format'] as String?) ?? '15 reds',
      frames: (d['frames'] as num?)?.toInt() ?? 3,
      clubId: (d['clubId'] as String?) ?? '',
      when: (d['when'] as String?) ?? '',
      message: (d['message'] as String?) ?? '',
    );
  }

  @override
  Future<List<Challenge>> challenges() async {
    final me = _fb.uid;
    final sent = await _challenges
        .where('fromId', isEqualTo: me)
        .where('status', whereIn: _open)
        .get();
    final received = await _challenges
        .where('toId', isEqualTo: me)
        .where('status', whereIn: _open)
        .get();
    // Challenges from or to a player you blocked are hidden, including any
    // that were open before the block.
    final blocked = {
      for (final d in (await _fb.meDoc.collection('blocked').get()).docs) d.id,
    };
    final docs =
        [...received.docs, ...sent.docs]
            .where(
              (d) =>
                  !blocked.contains(d.data()['fromId']) &&
                  !blocked.contains(d.data()['toId']),
            )
            .toList()
          ..sort((a, b) {
            final x = asDate(a.data()['createdAt']);
            final y = asDate(b.data()['createdAt']);
            if (x == null || y == null) return 0;
            return y.compareTo(x);
          });
    return docs.map(_challenge).toList();
  }

  MatchRecord _match(DocumentSnapshot<Json> doc) {
    final d = doc.data() ?? const <String, dynamic>{};
    final iAmA = d['playerA'] == _fb.uid;
    final other = (iAmA ? d['playerB'] : d['playerA']) as String;
    final framesA = (d['framesA'] as num?)?.toInt() ?? 0;
    final framesB = (d['framesB'] as num?)?.toInt() ?? 0;
    final status = switch (d['status']) {
      'confirmed' => MatchStatus.confirmed,
      'disputed' => MatchStatus.disputed,
      _ =>
        d['enteredBy'] == _fb.uid
            ? MatchStatus.awaiting
            : MatchStatus.toConfirm,
    };
    return MatchRecord(
      id: doc.id,
      opponentId: _fb.toAppId(other),
      mine: iAmA ? framesA : framesB,
      theirs: iAmA ? framesB : framesA,
      format: (d['format'] as String?) ?? '15 reds',
      frames: (d['frames'] as num?)?.toInt() ?? 3,
      clubId: (d['clubId'] as String?) ?? '',
      when: ageText(asDate(d['playedAt'])),
      status: status,
      highBreak: (d['highBreak'] as num?)?.toInt() ?? 0,
      delta: (d[iAmA ? 'ratingDeltaA' : 'ratingDeltaB'] as num?)?.toInt() ?? 0,
    );
  }

  /// The latest [kRecentMatches] results, newest first. A player with a long
  /// history is not read in full every time the Play tab loads.
  @override
  Future<List<MatchRecord>> matches() async {
    final me = _fb.uid;
    Future<QuerySnapshot<Json>> latest(String side) => _matches
        .where(side, isEqualTo: me)
        .orderBy('playedAt', descending: true)
        .limit(kRecentMatches)
        .get();
    final both = await Future.wait([latest('playerA'), latest('playerB')]);
    final docs = [...both[0].docs, ...both[1].docs]
      ..sort((a, b) {
        final x = asDate(a.data()['playedAt']);
        final y = asDate(b.data()['playedAt']);
        if (x == null || y == null) return 0;
        return y.compareTo(x);
      });
    return docs.take(kRecentMatches).map(_match).toList();
  }

  /// Wins and losses are counted on the profile by `confirmMatch`, with the
  /// best break, so totals cost one read.
  @override
  Future<PlayerStats> stats() async {
    final d = (await _fb.meDoc.get()).data() ?? const <String, dynamic>{};
    final won = (d['wins'] as num?)?.toInt() ?? 0;
    final lost = (d['losses'] as num?)?.toInt() ?? 0;
    return PlayerStats(
      played: won + lost,
      won: won,
      bestBreak: (d['bestBreak'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<HeadToHead> headToHead(String opponentId) async {
    final me = _fb.uid;
    final other = _fb.toUid(opponentId);
    final both = await Future.wait([
      _matches
          .where('playerA', isEqualTo: me)
          .where('playerB', isEqualTo: other)
          .where('status', isEqualTo: 'confirmed')
          .get(),
      _matches
          .where('playerA', isEqualTo: other)
          .where('playerB', isEqualTo: me)
          .where('status', isEqualTo: 'confirmed')
          .get(),
    ]);
    return HeadToHead.from([
      for (final snap in both) ...snap.docs.map(_match),
    ], opponentId);
  }

  Future<MatchRecord> _matchById(String id) async {
    final doc = await _matches.doc(id).get();
    if (!doc.exists) throw StateError('No match $id.');
    return _match(doc);
  }

  @override
  Future<Challenge> createChallenge(ChallengeDraft draft) async {
    final opponent = draft.opponentId;
    if (opponent == null) throw ArgumentError('Pick an opponent first.');
    final ref = _challenges.doc();
    await _fb.paced(
      'challenge',
      ref: ref.id,
      writes: (batch) => batch.set(ref, {
        'fromId': _fb.uid,
        'toId': _fb.toUid(opponent),
        'format': draft.format,
        'frames': draft.frames,
        'clubId': draft.clubId,
        'when': draft.when,
        'message': draft.message,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      }),
    );
    final all = await challenges();
    return all.firstWhere((c) => c.id == ref.id);
  }

  Future<void> _setStatus(String id, String status) =>
      _challenges.doc(id).update({'status': status});

  @override
  Future<void> acceptChallenge(String challengeId) =>
      _setStatus(challengeId, 'accepted');

  /// The challenger is told, with the reason when there is one (a Cloud
  /// Function writes the notification).
  @override
  Future<void> declineChallenge(String challengeId, {String? reason}) =>
      _challenges.doc(challengeId).update({
        'status': 'declined',
        'declineReason': ?reason,
      });

  /// Saves who cancelled, so the other player can be told.
  @override
  Future<void> cancelChallenge(String challengeId) => _challenges
      .doc(challengeId)
      .update({'status': 'cancelled', 'cancelledBy': _fb.uid});

  @override
  Future<MatchRecord> submitResult({
    required String challengeId,
    required int mine,
    required int theirs,
    required int highBreak,
  }) async {
    if (mine == theirs) {
      throw ArgumentError('A match cannot end in a draw.');
    }
    final challenge = await _challenges.doc(challengeId).get();
    final c = challenge.data();
    if (c == null) throw StateError('No such challenge.');
    final opponent =
        (c['fromId'] == _fb.uid ? c['toId'] : c['fromId']) as String;

    // The result uses the challenge's id: one result per challenge, and the
    // rules check it against that accepted challenge.
    final ref = _matches.doc(challengeId);
    await ref.set({
      'playerA': _fb.uid,
      'playerB': opponent,
      'framesA': mine,
      'framesB': theirs,
      'highBreak': highBreak,
      'format': c['format'],
      'frames': c['frames'],
      'clubId': c['clubId'],
      'enteredBy': _fb.uid,
      'status': 'awaitingConfirm',
      'playedAt': FieldValue.serverTimestamp(),
    });
    await _setStatus(challengeId, 'played');
    return _matchById(ref.id);
  }

  @override
  Future<MatchRecord> confirmResult(String matchId) async {
    await _fb.callFunction('confirmMatch', {'matchId': matchId});
    return _matchById(matchId);
  }

  /// The result is taken back and the match goes back to Upcoming, so either
  /// player can enter the score again. The function keeps a record of the
  /// dispute for staff and tells the player who entered it.
  @override
  Future<void> disputeResult(String matchId, {String? reason}) =>
      _fb.callFunction('disputeMatch', {'matchId': matchId, 'reason': ?reason});

  @override
  Future<MatchRecord> simulateOpponentConfirm(String matchId) {
    throw UnsupportedError('Only the real opponent can confirm a result.');
  }
}
