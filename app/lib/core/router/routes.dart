/// Every path in the app. Names follow the prototype screen ids.
abstract final class Routes {
  // Start
  static const splash = '/';
  static const welcome = '/welcome';
  static const otp = '/otp';
  static const otpError = '/otp-error';
  static const profileSetup = '/profile-setup';
  static const chooseStartingRating = '/starting-rating';
  static const pickClub = '/pick-club';
  static const findFriends = '/find-friends';

  // Tabs
  static const feed = '/feed';
  static const play = '/play';
  static const clubs = '/clubs';
  static const pros = '/pros';
  static const me = '/me';

  // Feed
  static const feedEmpty = '/feed/empty';
  static const compose = '/compose';
  static const postDetailPattern = '/post/:id';
  static String postDetail(String id) => '/post/$id';

  // Play
  static const newChallenge1 = '/challenge/new';
  static const newChallenge2 = '/challenge/new/setup';
  static const challengeSent = '/challenge/sent';
  static const challengeIncomingPattern = '/challenge/:id';
  static String challengeIncoming(String id) => '/challenge/$id';
  static const matchUpcomingPattern = '/upcoming/:id';
  static String matchUpcoming(String id) => '/upcoming/$id';
  static const enterResultPattern = '/result/enter/:id';
  static String enterResult(String id) => '/result/enter/$id';
  static const resultPendingPattern = '/result/pending/:id';
  static String resultPending(String id) => '/result/pending/$id';
  static const confirmResultPattern = '/result/confirm/:id';
  static String confirmResult(String id) => '/result/confirm/$id';
  static const resultConfirmedPattern = '/result/done/:id';
  static String resultConfirmed(String id) => '/result/done/$id';
  static const matches = '/matches';
  static const matchDetailPattern = '/match/:id';
  static String matchDetail(String id) => '/match/$id';

  // Friends
  static const friends = '/friends';
  static const addFriend = '/friends/add';
  static const friendRequests = '/friends/requests';
  static const friendProfilePattern = '/friend/:id';
  static String friendProfile(String id) => '/friend/$id';
  static const leaderboard = '/leaderboard';

  // Clubs
  static const suggestClub = '/clubs/suggest';
  static const clubDetailPattern = '/club/:id';
  static String clubDetail(String id) => '/club/$id';
  static const clubMembersPattern = '/club/:id/members';
  static String clubMembers(String id) => '/club/$id/members';

  // Pros
  static const proDetailPattern = '/pro/:id';
  static String proDetail(String id) => '/pro/$id';

  // Profile
  static const editProfile = '/me/edit';
  static const notifications = '/notifications';
  static const settings = '/settings';
  static const notifSettings = '/settings/notifications';
  static const privacy = '/settings/privacy';
  static const blocked = '/settings/blocked';
  static const help = '/settings/help';
  static const moderation = '/settings/moderation';

  // States, kept as routes so they can be opened and tested on their own
  static const noConnection = '/states/no-connection';
  static const loading = '/feed/loading';
}
