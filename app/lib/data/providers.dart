import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/state_holder.dart';
import 'mock/mock_database.dart';
import 'mock/mock_repositories.dart';
import 'models/app_notification.dart';
import 'models/challenge.dart';
import 'models/club.dart';
import 'models/match_record.dart';
import 'models/person.dart';
import 'models/post.dart';
import 'models/pro_player.dart';
import 'repositories/auth_repository.dart';
import 'repositories/clubs_repository.dart';
import 'repositories/feed_repository.dart';
import 'repositories/friends_repository.dart';
import 'repositories/play_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/pros_repository.dart';

// -----------------------------------------------------------------------------
// Repositories. Screens never touch Firebase directly. They read these
// providers. The last phase swaps the mock implementations for the Firebase
// ones in `data/firebase/` and only this block changes.
// -----------------------------------------------------------------------------

final mockDatabaseProvider = Provider<MockDatabase>((ref) => MockDatabase());

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => MockAuthRepository(ref.watch(mockDatabaseProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => MockProfileRepository(ref.watch(mockDatabaseProvider)),
);

final friendsRepositoryProvider = Provider<FriendsRepository>(
  (ref) => MockFriendsRepository(ref.watch(mockDatabaseProvider)),
);

final playRepositoryProvider = Provider<PlayRepository>(
  (ref) => MockPlayRepository(ref.watch(mockDatabaseProvider)),
);

final feedRepositoryProvider = Provider<FeedRepository>(
  (ref) => MockFeedRepository(ref.watch(mockDatabaseProvider)),
);

final clubsRepositoryProvider = Provider<ClubsRepository>(
  (ref) => MockClubsRepository(ref.watch(mockDatabaseProvider)),
);

final prosRepositoryProvider = Provider<ProsRepository>(
  (ref) => MockProsRepository(ref.watch(mockDatabaseProvider)),
);

// -----------------------------------------------------------------------------
// Shared reads.
// -----------------------------------------------------------------------------

final meProvider = FutureProvider<Person>(
  (ref) => ref.watch(profileRepositoryProvider).me(),
);

final personProvider = FutureProvider.family<Person?, String>(
  (ref, id) => ref.watch(friendsRepositoryProvider).person(id),
);

final friendsProvider = FutureProvider<List<Person>>(
  (ref) => ref.watch(friendsRepositoryProvider).friends(),
);

final incomingRequestsProvider = FutureProvider<List<Person>>(
  (ref) => ref.watch(friendsRepositoryProvider).incomingRequests(),
);

final blockedProvider = FutureProvider<List<Person>>(
  (ref) => ref.watch(friendsRepositoryProvider).blocked(),
);

final suggestionsProvider = FutureProvider<List<Person>>(
  (ref) => ref.watch(friendsRepositoryProvider).suggestions(),
);

final peopleSearchProvider = FutureProvider.family<List<Person>, String>(
  (ref, query) => ref.watch(friendsRepositoryProvider).search(query),
);

final challengesProvider = FutureProvider<List<Challenge>>(
  (ref) => ref.watch(playRepositoryProvider).challenges(),
);

final matchesProvider = FutureProvider<List<MatchRecord>>(
  (ref) => ref.watch(playRepositoryProvider).matches(),
);

final postsProvider = FutureProvider<List<Post>>(
  (ref) => ref.watch(feedRepositoryProvider).posts(),
);

final clubsProvider = FutureProvider<List<Club>>(
  (ref) => ref.watch(clubsRepositoryProvider).clubs(),
);

final prosProvider = FutureProvider<List<ProPlayer>>(
  (ref) => ref.watch(prosRepositoryProvider).pros(),
);

final followedProsProvider = FutureProvider<Set<String>>(
  (ref) => ref.watch(prosRepositoryProvider).followedIds(),
);

final notificationsProvider = FutureProvider<List<AppNotification>>(
  (ref) => ref.watch(profileRepositoryProvider).notifications(),
);

final notificationPrefsProvider = FutureProvider<NotificationPrefs>(
  (ref) => ref.watch(profileRepositoryProvider).notificationPrefs(),
);

final challengeAudienceProvider = FutureProvider<ChallengeAudience>(
  (ref) => ref.watch(profileRepositoryProvider).challengeAudience(),
);

// -----------------------------------------------------------------------------
// Derived reads.
// -----------------------------------------------------------------------------

/// Totals from confirmed matches only.
final statsProvider = FutureProvider<PlayerStats>((ref) async {
  return PlayerStats.from(await ref.watch(matchesProvider.future));
});

/// Head-to-head against one friend, from confirmed matches only.
final headToHeadProvider = FutureProvider.family<HeadToHead, String>((
  ref,
  opponentId,
) async {
  final games = (await ref.watch(matchesProvider.future))
      .where((m) => m.isConfirmed && m.opponentId == opponentId);
  return HeadToHead(
    games.where((m) => m.won).length,
    games.where((m) => !m.won).length,
  );
});

/// Number of unread notifications, for the bell dot.
final unreadCountProvider = FutureProvider<int>((ref) async {
  final list = await ref.watch(notificationsProvider.future);
  return list.where((n) => n.unread).length;
});

/// Things waiting on the player: incoming challenges and results to confirm.
/// Shown as the badge on the Play tab.
final playBadgeCountProvider = FutureProvider<int>((ref) async {
  final challenges = await ref.watch(challengesProvider.future);
  final matches = await ref.watch(matchesProvider.future);
  return challenges.where((c) => c.isIncomingPending).length +
      matches.where((m) => m.status == MatchStatus.toConfirm).length;
});

// -----------------------------------------------------------------------------
// By-id reads.
// -----------------------------------------------------------------------------

final clubProvider = FutureProvider.family<Club, String>((ref, id) async {
  final all = await ref.watch(clubsProvider.future);
  return all.firstWhere((c) => c.id == id, orElse: () => all.first);
});

final matchProvider = FutureProvider.family<MatchRecord, String>((
  ref,
  id,
) async {
  final all = await ref.watch(matchesProvider.future);
  return all.firstWhere((m) => m.id == id);
});

final challengeProvider = FutureProvider.family<Challenge, String>((
  ref,
  id,
) async {
  final all = await ref.watch(challengesProvider.future);
  return all.firstWhere((c) => c.id == id);
});

final postProvider = FutureProvider.family<Post, String>((ref, id) async {
  final all = await ref.watch(postsProvider.future);
  return all.firstWhere((p) => p.id == id);
});

final proProvider = FutureProvider.family<ProPlayer, String>((ref, id) async {
  final all = await ref.watch(prosProvider.future);
  return all.firstWhere((p) => p.id == id);
});

// -----------------------------------------------------------------------------
// Shared screen state.
// -----------------------------------------------------------------------------

/// What the player is setting up on the two "new challenge" screens. Shared
/// because a friend's profile, a match and a club can all start a challenge.
class ChallengeDraftNotifier extends Notifier<ChallengeDraft> {
  @override
  ChallengeDraft build() => const ChallengeDraft();

  /// Starts a fresh draft against [opponentId]. Keeps the club.
  void startWith(String opponentId) {
    state = ChallengeDraft(opponentId: opponentId, clubId: state.clubId);
  }

  void setClub(String clubId) => state = state.copyWith(clubId: clubId);

  void update(ChallengeDraft Function(ChallengeDraft draft) change) {
    state = change(state);
  }
}

final challengeDraftProvider =
    NotifierProvider<ChallengeDraftNotifier, ChallengeDraft>(
      ChallengeDraftNotifier.new,
    );

/// The 10 digits typed after +92 on the welcome screen. Shared because
/// signing out clears it.
final phoneProvider = holder<String>('');

/// The 6-digit code typed on the code screen. Cleared on sign out too.
final otpCodeProvider = holder<String>('');

/// Re-reads everything after a change. Cheap, and always right.
extension DataRefresh on Ref {
  void refreshAllData() {
    invalidate(meProvider);
    invalidate(personProvider);
    invalidate(friendsProvider);
    invalidate(incomingRequestsProvider);
    invalidate(blockedProvider);
    invalidate(suggestionsProvider);
    invalidate(peopleSearchProvider);
    invalidate(challengesProvider);
    invalidate(matchesProvider);
    invalidate(postsProvider);
    invalidate(clubsProvider);
    invalidate(followedProsProvider);
    invalidate(notificationsProvider);
    invalidate(notificationPrefsProvider);
    invalidate(challengeAudienceProvider);
  }
}
