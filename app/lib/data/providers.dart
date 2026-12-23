import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../core/utils/state_holder.dart';
import 'firebase/firebase_auth_repository.dart';
import 'firebase/firebase_bootstrap.dart';
import 'firebase/firebase_clubs_repository.dart';
import 'firebase/firebase_feed_repository.dart';
import 'firebase/firebase_friends_repository.dart';
import 'firebase/firebase_play_repository.dart';
import 'firebase/firebase_profile_repository.dart';
import 'firebase/firebase_moderation_repository.dart';
import 'firebase/firebase_pros_repository.dart';
import 'firebase/firebase_push_repository.dart';
import 'firebase/firebase_services.dart';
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
import 'repositories/moderation_repository.dart';
import 'repositories/pros_repository.dart';
import 'repositories/push_repository.dart';

// -----------------------------------------------------------------------------
// Repositories. Screens never touch Firebase directly. They read these
// providers. The last phase swaps the mock implementations for the Firebase
// ones in `data/firebase/` and only this block changes.
// -----------------------------------------------------------------------------

final mockDatabaseProvider = Provider<MockDatabase>((ref) => MockDatabase());

/// Only read when [kUseFirebase] is true, so the sample-data app and the
/// tests never touch the Firebase plugins.
final firebaseServicesProvider = Provider<FirebaseServices>(
  (ref) => FirebaseServices(),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => kUseFirebase
      ? FirebaseAuthRepository(ref.watch(firebaseServicesProvider))
      : MockAuthRepository(ref.watch(mockDatabaseProvider)),
);

final moderationRepositoryProvider = Provider<ModerationRepository>(
  (ref) => kUseFirebase
      ? FirebaseModerationRepository(ref.watch(firebaseServicesProvider))
      : const NoModerationRepository(),
);

/// True when the signed-in player is a moderator (Settings shows Moderation).
final isModeratorProvider = FutureProvider<bool>(
  (ref) => ref.watch(moderationRepositoryProvider).isModerator(),
);

final pushRepositoryProvider = Provider<PushRepository>(
  (ref) => kUseFirebase
      ? FirebasePushRepository(ref.watch(firebaseServicesProvider))
      : const NoPushRepository(),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => kUseFirebase
      ? FirebaseProfileRepository(ref.watch(firebaseServicesProvider))
      : MockProfileRepository(ref.watch(mockDatabaseProvider)),
);

final friendsRepositoryProvider = Provider<FriendsRepository>(
  (ref) => kUseFirebase
      ? FirebaseFriendsRepository(ref.watch(firebaseServicesProvider))
      : MockFriendsRepository(ref.watch(mockDatabaseProvider)),
);

final playRepositoryProvider = Provider<PlayRepository>(
  (ref) => kUseFirebase
      ? FirebasePlayRepository(ref.watch(firebaseServicesProvider))
      : MockPlayRepository(ref.watch(mockDatabaseProvider)),
);

final feedRepositoryProvider = Provider<FeedRepository>(
  (ref) => kUseFirebase
      ? FirebaseFeedRepository(ref.watch(firebaseServicesProvider))
      : MockFeedRepository(ref.watch(mockDatabaseProvider)),
);

final clubsRepositoryProvider = Provider<ClubsRepository>(
  (ref) => kUseFirebase
      ? FirebaseClubsRepository(ref.watch(firebaseServicesProvider))
      : MockClubsRepository(ref.watch(mockDatabaseProvider)),
);

final prosRepositoryProvider = Provider<ProsRepository>(
  (ref) => kUseFirebase
      ? FirebaseProsRepository(ref.watch(firebaseServicesProvider))
      : MockProsRepository(ref.watch(mockDatabaseProvider)),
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

/// The comments on one post, read when the post is opened.
final commentsProvider = FutureProvider.family<List<Comment>, String>(
  (ref, postId) => ref.watch(feedRepositoryProvider).comments(postId),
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

/// Totals from confirmed matches only. Read again whenever the match list is.
final statsProvider = FutureProvider<PlayerStats>((ref) async {
  await ref.watch(matchesProvider.future);
  return ref.watch(playRepositoryProvider).stats();
});

/// Head-to-head against one friend, from confirmed matches only.
///
/// When the latest results are the player's whole history, they answer it
/// for free. Only a player with a long history asks the database, one
/// opponent at a time.
final headToHeadProvider = FutureProvider.family<HeadToHead, String>((
  ref,
  opponentId,
) async {
  final recent = await ref.watch(matchesProvider.future);
  if (recent.length < kRecentMatches) {
    return HeadToHead.from(recent, opponentId);
  }
  return ref.watch(playRepositoryProvider).headToHead(opponentId);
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

/// A club by id. A match can name a club that has since been removed, or no
/// club at all, so an unknown id gives a plain placeholder rather than some
/// other club (or an error when there are no clubs yet).
final clubProvider = FutureProvider.family<Club, String>((ref, id) async {
  final all = await ref.watch(clubsProvider.future);
  for (final c in all) {
    if (c.id == id) return c;
  }
  return Club(
    id: id,
    name: 'Club not set',
    area: '',
    city: '',
    tables: 0,
    hours: '',
    members: 0,
    about: '',
  );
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

/// Every piece of data a screen can show.
List<ProviderOrFamily> get _allData => [
  meProvider,
  personProvider,
  friendsProvider,
  incomingRequestsProvider,
  blockedProvider,
  suggestionsProvider,
  peopleSearchProvider,
  challengesProvider,
  matchesProvider,
  postsProvider,
  commentsProvider,
  clubsProvider,
  followedProsProvider,
  notificationsProvider,
  notificationPrefsProvider,
  challengeAudienceProvider,
  isModeratorProvider,
];

/// What to read again when a notification of each kind arrives (another
/// player sent a challenge, entered or settled a result, sent a friend
/// request). Only what that kind can change, so a Shabash does not re-read
/// the match history.
List<ProviderOrFamily> _changedBy(NotificationKind kind) => [
  notificationsProvider,
  ...switch (kind) {
    NotificationKind.challenge => [challengesProvider],
    // A confirmed result moves the rating on the profile.
    NotificationKind.result => [
      challengesProvider,
      matchesProvider,
      meProvider,
    ],
    NotificationKind.friendRequest => [incomingRequestsProvider],
    NotificationKind.shabash || NotificationKind.club => const [],
  },
];

/// Re-reads everything after a change. Riverpod only fetches again what a
/// screen is showing right now, so this is cheap and always right.
extension DataRefresh on Ref {
  void refreshAllData() {
    for (final p in _allData) {
      invalidate(p);
    }
  }
}

/// The same from a widget (see `LiveRefresh` in app.dart).
extension WidgetDataRefresh on WidgetRef {
  void refreshAllData() {
    for (final p in _allData) {
      invalidate(p);
    }
  }

  /// After a notification of [kind] arrives.
  void refreshAfter(NotificationKind kind) {
    for (final p in _changedBy(kind)) {
      invalidate(p);
    }
  }
}
