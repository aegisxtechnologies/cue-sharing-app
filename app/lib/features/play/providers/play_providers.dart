import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/state_holder.dart';
import '../../../data/models/challenge.dart';
import '../../../data/models/club.dart';
import '../../../data/models/match_record.dart';
import '../../../data/models/person.dart';
import '../../../data/providers.dart';

/// The Play tab: everything on one screen, loaded together.
@immutable
class PlayDashboard {
  const PlayDashboard({
    required this.me,
    required this.stats,
    required this.incoming,
    required this.upcoming,
    required this.sent,
    required this.toConfirm,
    required this.awaiting,
    required this.recent,
    required this.friends,
  });

  final Person me;
  final PlayerStats stats;

  /// Challenges waiting for the player to accept or decline.
  final List<Challenge> incoming;

  /// Accepted challenges, not played yet.
  final List<Challenge> upcoming;

  /// Challenges the player sent that are still pending.
  final List<Challenge> sent;

  /// Results the opponent entered, waiting for the player to confirm.
  final List<MatchRecord> toConfirm;

  /// Results the player entered, waiting for the opponent.
  final List<MatchRecord> awaiting;

  /// The last three confirmed matches.
  final List<MatchRecord> recent;
  final List<Person> friends;
}

final playDashboardProvider = FutureProvider<PlayDashboard>((ref) async {
  final me = await ref.watch(meProvider.future);
  final challenges = await ref.watch(challengesProvider.future);
  final matches = await ref.watch(matchesProvider.future);
  final friends = await ref.watch(friendsProvider.future);

  return PlayDashboard(
    me: me,
    stats: await ref.watch(statsProvider.future),
    incoming: challenges.where((c) => c.isIncomingPending).toList(),
    upcoming: challenges
        .where((c) => c.status == ChallengeStatus.accepted)
        .toList(),
    sent: challenges
        .where(
          (c) =>
              c.direction == ChallengeDirection.outgoing &&
              c.status == ChallengeStatus.pending,
        )
        .toList(),
    toConfirm: matches.where((m) => m.status == MatchStatus.toConfirm).toList(),
    awaiting: matches.where((m) => m.status == MatchStatus.awaiting).toList(),
    recent: matches.where((m) => m.isConfirmed).take(3).toList(),
    friends: friends,
  );
});

/// A challenge with the people and club it refers to.
@immutable
class ChallengeView {
  const ChallengeView({
    required this.challenge,
    required this.opponent,
    required this.club,
    required this.headToHead,
  });

  final Challenge challenge;
  final Person opponent;
  final Club club;
  final HeadToHead headToHead;
}

final challengeViewProvider = FutureProvider.family<ChallengeView, String>((
  ref,
  id,
) async {
  final challenge = await ref.watch(challengeProvider(id).future);
  return ChallengeView(
    challenge: challenge,
    opponent: (await ref.watch(personProvider(challenge.opponentId).future))!,
    club: await ref.watch(clubProvider(challenge.clubId).future),
    headToHead: await ref.watch(
      headToHeadProvider(challenge.opponentId).future,
    ),
  );
});

/// A match with the people and club it refers to.
@immutable
class MatchView {
  const MatchView({
    required this.match,
    required this.me,
    required this.opponent,
    required this.club,
  });

  final MatchRecord match;
  final Person me;
  final Person opponent;
  final Club club;
}

final matchViewProvider = FutureProvider.family<MatchView, String>((
  ref,
  id,
) async {
  final match = await ref.watch(matchProvider(id).future);
  return MatchView(
    match: match,
    me: await ref.watch(meProvider.future),
    opponent: (await ref.watch(personProvider(match.opponentId).future))!,
    club: await ref.watch(clubProvider(match.clubId).future),
  );
});

/// The score being entered on "Enter result".
@immutable
class ResultEntry {
  const ResultEntry({this.mine = 0, this.theirs = 0, this.highBreak = ''});

  final int mine;
  final int theirs;
  final String highBreak;

  ResultEntry copyWith({int? mine, int? theirs, String? highBreak}) {
    return ResultEntry(
      mine: mine ?? this.mine,
      theirs: theirs ?? this.theirs,
      highBreak: highBreak ?? this.highBreak,
    );
  }
}

final resultEntryProvider = holder<ResultEntry>(const ResultEntry());

/// "All", "Won" or "Lost" on the matches list.
enum MatchFilter { all, won, lost }

final matchFilterProvider = holder<MatchFilter>(MatchFilter.all);

class PlayActions {
  PlayActions(this._ref);

  final Ref _ref;

  Future<void> sendChallenge() async {
    final draft = _ref.read(challengeDraftProvider);
    await _ref.read(playRepositoryProvider).createChallenge(draft);
    _ref.refreshAllData();
  }

  Future<void> accept(String challengeId) async {
    await _ref.read(playRepositoryProvider).acceptChallenge(challengeId);
    _ref.refreshAllData();
  }

  Future<void> decline(String challengeId, {String? reason}) async {
    await _ref
        .read(playRepositoryProvider)
        .declineChallenge(challengeId, reason: reason);
    _ref.refreshAllData();
  }

  Future<void> cancel(String challengeId) async {
    await _ref.read(playRepositoryProvider).cancelChallenge(challengeId);
    _ref.refreshAllData();
  }

  /// Sends the entered score. It then waits for the opponent to confirm.
  Future<MatchRecord> submitResult(String challengeId) async {
    final entry = _ref.read(resultEntryProvider);
    final match = await _ref
        .read(playRepositoryProvider)
        .submitResult(
          challengeId: challengeId,
          mine: entry.mine,
          theirs: entry.theirs,
          highBreak: int.tryParse(entry.highBreak) ?? 0,
        );
    _ref.read(resultEntryProvider.notifier).set(const ResultEntry());
    _ref.refreshAllData();
    return match;
  }

  /// The player confirms a result the opponent entered.
  Future<MatchRecord> confirm(String matchId) async {
    final match = await _ref
        .read(playRepositoryProvider)
        .confirmResult(matchId);
    _ref.refreshAllData();
    return match;
  }

  Future<void> dispute(String matchId, {String? reason}) async {
    await _ref
        .read(playRepositoryProvider)
        .disputeResult(matchId, reason: reason);
    _ref.refreshAllData();
  }

  /// Developer helper: plays the opponent confirming.
  Future<MatchRecord> simulateOpponentConfirm(String matchId) async {
    final match = await _ref
        .read(playRepositoryProvider)
        .simulateOpponentConfirm(matchId);
    _ref.refreshAllData();
    return match;
  }

  Future<void> shareResult(String matchId) async {
    await _ref.read(feedRepositoryProvider).shareResult(matchId);
    _ref.refreshAllData();
  }
}

final playActionsProvider = Provider<PlayActions>(PlayActions.new);
