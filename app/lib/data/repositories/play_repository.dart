import '../models/challenge.dart';
import '../models/match_record.dart';

/// Challenges and results.
///
/// Rule: a result counts only after the other player confirms it, and the
/// rating changes only then. The rating is written by a Cloud Function, never
/// by the app. Implementations that talk to Firebase must not compute it.
abstract interface class PlayRepository {
  Future<List<Challenge>> challenges();

  Future<List<MatchRecord>> matches();

  Future<Challenge> createChallenge(ChallengeDraft draft);

  Future<void> acceptChallenge(String challengeId);

  /// [reason] is one of the decline reasons, or null for "just decline".
  /// The challenger is told.
  Future<void> declineChallenge(String challengeId, {String? reason});

  Future<void> cancelChallenge(String challengeId);

  /// The signed-in player enters a score. It waits for the opponent.
  Future<MatchRecord> submitResult({
    required String challengeId,
    required int mine,
    required int theirs,
    required int highBreak,
  });

  /// The signed-in player confirms a score the opponent entered.
  Future<MatchRecord> confirmResult(String matchId);

  /// The signed-in player disputes a score the opponent entered.
  Future<void> disputeResult(String matchId, {String? reason});

  /// Mock only. Lets a developer play the opponent's confirmation. A
  /// Firebase implementation throws [UnsupportedError].
  Future<MatchRecord> simulateOpponentConfirm(String matchId);
}
