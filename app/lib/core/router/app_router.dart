import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/clubs/screens/club_detail_screen.dart';
import '../../features/clubs/screens/club_members_screen.dart';
import '../../features/clubs/screens/clubs_screen.dart';
import '../../features/clubs/screens/suggest_club_screen.dart';
import '../../features/feed/screens/compose_screen.dart';
import '../../features/feed/screens/feed_empty_screen.dart';
import '../../features/feed/screens/feed_screen.dart';
import '../../features/feed/screens/post_detail_screen.dart';
import '../../features/friends/screens/add_friend_screen.dart';
import '../../features/friends/screens/friend_profile_screen.dart';
import '../../features/friends/screens/friend_requests_screen.dart';
import '../../features/friends/screens/friends_screen.dart';
import '../../features/friends/screens/leaderboard_screen.dart';
import '../../features/play/screens/challenge_incoming_screen.dart';
import '../../features/play/screens/challenge_sent_screen.dart';
import '../../features/play/screens/confirm_result_screen.dart';
import '../../features/play/screens/enter_result_screen.dart';
import '../../features/play/screens/match_detail_screen.dart';
import '../../features/play/screens/match_upcoming_screen.dart';
import '../../features/play/screens/matches_screen.dart';
import '../../features/play/screens/new_challenge1_screen.dart';
import '../../features/play/screens/new_challenge2_screen.dart';
import '../../features/play/screens/play_screen.dart';
import '../../features/play/screens/result_confirmed_screen.dart';
import '../../features/play/screens/result_pending_screen.dart';
import '../../features/admin/screens/moderation_screen.dart';
import '../../features/profile/screens/blocked_screen.dart';
import '../../features/profile/screens/edit_profile_screen.dart';
import '../../features/profile/screens/help_screen.dart';
import '../../features/profile/screens/me_screen.dart';
import '../../features/profile/screens/notif_settings_screen.dart';
import '../../features/profile/screens/notifications_screen.dart';
import '../../features/profile/screens/privacy_screen.dart';
import '../../features/profile/screens/settings_screen.dart';
import '../../features/pros/screens/pro_detail_screen.dart';
import '../../features/pros/screens/pros_screen.dart';
import '../../features/start/screens/choose_starting_rating_screen.dart';
import '../../features/start/screens/find_friends_screen.dart';
import '../../features/start/screens/otp_error_screen.dart';
import '../../features/start/screens/otp_screen.dart';
import '../../features/start/screens/pick_club_screen.dart';
import '../../features/start/screens/profile_setup_screen.dart';
import '../../features/start/screens/splash_screen.dart';
import '../../features/start/screens/welcome_screen.dart';
import '../../features/states/screens/loading_screen.dart';
import '../../features/states/screens/no_connection_screen.dart';
import 'app_shell.dart';
import 'routes.dart';

/// The one router. Sign-in is a mock for now, so the app always opens on the
/// splash screen.
final routerProvider = Provider<GoRouter>((ref) => buildRouter());

GoRouter buildRouter({String initialLocation = Routes.splash}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      // The five tabs. They keep the bottom navigation bar.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.feed,
                builder: (context, state) => const FeedScreen(),
                routes: [
                  GoRoute(
                    path: 'empty',
                    builder: (context, state) => const FeedEmptyScreen(),
                  ),
                  GoRoute(
                    path: 'loading',
                    builder: (context, state) => const LoadingScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.play,
                builder: (context, state) => const PlayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.clubs,
                builder: (context, state) => const ClubsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.pros,
                builder: (context, state) => const ProsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.me,
                builder: (context, state) => const MeScreen(),
              ),
            ],
          ),
        ],
      ),

      // Start
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: Routes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(path: Routes.otp, builder: (context, state) => const OtpScreen()),
      GoRoute(
        path: Routes.otpError,
        builder: (context, state) => const OtpErrorScreen(),
      ),
      GoRoute(
        path: Routes.profileSetup,
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: Routes.chooseStartingRating,
        builder: (context, state) => const ChooseStartingRatingScreen(),
      ),
      GoRoute(
        path: Routes.pickClub,
        builder: (context, state) => const PickClubScreen(),
      ),
      GoRoute(
        path: Routes.findFriends,
        builder: (context, state) => const FindFriendsScreen(),
      ),

      // Feed
      GoRoute(
        path: Routes.compose,
        builder: (context, state) => const ComposeScreen(),
      ),
      GoRoute(
        path: Routes.postDetailPattern,
        builder: (context, state) =>
            PostDetailScreen(postId: state.pathParameters['id']!),
      ),

      // Play. The fixed paths come before ':id' so "new" is not read as an id.
      GoRoute(
        path: Routes.newChallenge1,
        builder: (context, state) => const NewChallenge1Screen(),
      ),
      GoRoute(
        path: Routes.newChallenge2,
        builder: (context, state) => const NewChallenge2Screen(),
      ),
      GoRoute(
        path: Routes.challengeSent,
        builder: (context, state) => const ChallengeSentScreen(),
      ),
      GoRoute(
        path: Routes.challengeIncomingPattern,
        builder: (context, state) =>
            ChallengeIncomingScreen(challengeId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.matchUpcomingPattern,
        builder: (context, state) =>
            MatchUpcomingScreen(challengeId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.enterResultPattern,
        builder: (context, state) =>
            EnterResultScreen(challengeId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.resultPendingPattern,
        builder: (context, state) =>
            ResultPendingScreen(matchId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.confirmResultPattern,
        builder: (context, state) =>
            ConfirmResultScreen(matchId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.resultConfirmedPattern,
        builder: (context, state) =>
            ResultConfirmedScreen(matchId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.matches,
        builder: (context, state) => const MatchesScreen(),
      ),
      GoRoute(
        path: Routes.matchDetailPattern,
        builder: (context, state) =>
            MatchDetailScreen(matchId: state.pathParameters['id']!),
      ),

      // Friends
      GoRoute(
        path: Routes.friends,
        builder: (context, state) => const FriendsScreen(),
      ),
      GoRoute(
        path: Routes.addFriend,
        builder: (context, state) => const AddFriendScreen(),
      ),
      GoRoute(
        path: Routes.friendRequests,
        builder: (context, state) => const FriendRequestsScreen(),
      ),
      GoRoute(
        path: Routes.friendProfilePattern,
        builder: (context, state) =>
            FriendProfileScreen(personId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.leaderboard,
        builder: (context, state) => const LeaderboardScreen(),
      ),

      // Clubs
      GoRoute(
        path: Routes.suggestClub,
        builder: (context, state) => const SuggestClubScreen(),
      ),
      GoRoute(
        path: Routes.clubDetailPattern,
        builder: (context, state) =>
            ClubDetailScreen(clubId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.clubMembersPattern,
        builder: (context, state) =>
            ClubMembersScreen(clubId: state.pathParameters['id']!),
      ),

      // Pros
      GoRoute(
        path: Routes.proDetailPattern,
        builder: (context, state) =>
            ProDetailScreen(proId: state.pathParameters['id']!),
      ),

      // Profile
      GoRoute(
        path: Routes.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: Routes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: Routes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: Routes.notifSettings,
        builder: (context, state) => const NotifSettingsScreen(),
      ),
      GoRoute(
        path: Routes.privacy,
        builder: (context, state) => const PrivacyScreen(),
      ),
      GoRoute(
        path: Routes.blocked,
        builder: (context, state) => const BlockedScreen(),
      ),
      GoRoute(
        path: Routes.help,
        builder: (context, state) => const HelpScreen(),
      ),
      GoRoute(
        path: Routes.moderation,
        builder: (context, state) => const ModerationScreen(),
      ),

      // States
      GoRoute(
        path: Routes.noConnection,
        builder: (context, state) => const NoConnectionScreen(),
      ),
    ],
  );
}
