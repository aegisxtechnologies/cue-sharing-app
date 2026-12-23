import 'dart:typed_data';

import '../models/app_notification.dart';
import '../models/challenge.dart';
import '../models/club.dart';
import '../models/match_record.dart';
import '../models/person.dart';
import '../models/post.dart';
import '../models/pro_player.dart';
import '../repositories/auth_repository.dart';
import '../repositories/clubs_repository.dart';
import '../repositories/feed_repository.dart';
import '../repositories/friends_repository.dart';
import '../repositories/play_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/pros_repository.dart';
import 'mock_database.dart';

/// The code the prototype treats as wrong. Any other 6 digits work.
const String kMockWrongCode = '000000';

class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._db);

  // ignore: unused_field
  final MockDatabase _db;

  // The sample data always starts at the welcome screen.
  @override
  bool get isSignedIn => false;

  @override
  Future<bool> hasProfile() async => false;

  @override
  Future<bool> signInWithGoogle() async => true;

  @override
  Future<bool> signInAsTestPlayer(String name) async => true;

  @override
  Future<void> sendOtp(String phoneDigits) async {}

  @override
  Future<bool> verifyOtp(String code) async => code != kMockWrongCode;

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount() async {}
}

class MockProfileRepository implements ProfileRepository {
  MockProfileRepository(this._db);

  final MockDatabase _db;

  @override
  Future<Person> me() async => _db.me;

  /// The sample data has no storage. The photo is not kept.
  @override
  Future<void> setPhoto(Uint8List bytes) async {}

  @override
  Future<bool> isUsernameFree(String handle) async {
    final wanted = handle.trim().toLowerCase();
    return !_db.people.values.any((p) => !p.isMe && p.handle == wanted);
  }

  @override
  Future<Person> updateMe({
    String? name,
    String? handle,
    String? city,
    StartingRating? startingRating,
  }) async {
    final rating = _db.hasSelectedStartingRating ? null : startingRating?.elo;
    _db.putPerson(
      _db.me.copyWith(name: name, handle: handle, city: city, rating: rating),
    );
    if (rating != null) _db.hasSelectedStartingRating = true;
    return _db.me;
  }

  @override
  Future<List<AppNotification>> notifications() async =>
      List.unmodifiable(_db.notifications);

  /// Nobody else changes the sample data.
  @override
  Stream<NotificationKind> newNotifications() => const Stream.empty();

  @override
  Future<void> markNotificationRead(String id) async {
    _db.notifications = [
      for (final n in _db.notifications)
        n.id == id ? n.copyWith(unread: false) : n,
    ];
  }

  @override
  Future<void> markAllNotificationsRead() async {
    _db.notifications = [
      for (final n in _db.notifications) n.copyWith(unread: false),
    ];
  }

  @override
  Future<NotificationPrefs> notificationPrefs() async => _db.notificationPrefs;

  @override
  Future<void> setNotificationPrefs(NotificationPrefs prefs) async {
    _db.notificationPrefs = prefs;
  }

  @override
  Future<ChallengeAudience> challengeAudience() async => _db.challengeAudience;

  @override
  Future<void> setChallengeAudience(ChallengeAudience audience) async {
    _db.challengeAudience = audience;
  }
}

class MockFriendsRepository implements FriendsRepository {
  MockFriendsRepository(this._db);

  final MockDatabase _db;

  Iterable<Person> get _others =>
      _db.people.values.where((p) => !p.isMe && p.id != Person.cueUpId);

  void _setRelation(String id, Relation relation) {
    _db.putPerson(_db.requirePerson(id).copyWith(relation: relation));
  }

  @override
  Future<Person?> person(String id) async => _db.people[id];

  @override
  Future<List<Person>> friends() async =>
      _others.where((p) => p.relation == Relation.friend).toList();

  @override
  Future<List<Person>> search(String query) async {
    final q = query.trim().toLowerCase();
    return _others
        .where(
          (p) =>
              p.relation != Relation.friend &&
              p.relation != Relation.blocked &&
              (q.isEmpty ||
                  p.name.toLowerCase().contains(q) ||
                  p.handle.contains(q)),
        )
        .toList();
  }

  @override
  Future<List<Person>> suggestions() async => [
    for (final id in const ['6', '7', '9']) _db.requirePerson(id),
  ];

  @override
  Future<List<Person>> incomingRequests() async =>
      _others.where((p) => p.relation == Relation.incoming).toList();

  @override
  Future<List<Person>> blocked() async =>
      _others.where((p) => p.relation == Relation.blocked).toList();

  @override
  Future<void> sendRequest(String personId) async =>
      _setRelation(personId, Relation.requested);

  @override
  Future<void> acceptRequest(String personId) async =>
      _setRelation(personId, Relation.friend);

  @override
  Future<void> declineRequest(String personId) async =>
      _setRelation(personId, Relation.none);

  @override
  Future<void> removeFriend(String personId) async =>
      _setRelation(personId, Relation.none);

  @override
  Future<void> block(String personId) async =>
      _setRelation(personId, Relation.blocked);

  @override
  Future<void> unblock(String personId) async =>
      _setRelation(personId, Relation.none);
}

class MockPlayRepository implements PlayRepository {
  MockPlayRepository(this._db);

  final MockDatabase _db;

  @override
  Future<List<Challenge>> challenges() async =>
      List.unmodifiable(_db.challenges);

  @override
  Future<List<MatchRecord>> matches() async => List.unmodifiable(_db.matches);

  @override
  Future<PlayerStats> stats() async => PlayerStats.from(_db.matches);

  @override
  Future<HeadToHead> headToHead(String opponentId) async =>
      HeadToHead.from(_db.matches, opponentId);

  @override
  Future<Challenge> createChallenge(ChallengeDraft draft) async {
    final c = Challenge(
      id: _db.nextId(),
      opponentId: draft.opponentId ?? '2',
      direction: ChallengeDirection.outgoing,
      status: ChallengeStatus.pending,
      format: draft.format,
      frames: draft.frames,
      clubId: draft.clubId,
      when: draft.when,
      message: draft.message,
    );
    _db.challenges = [..._db.challenges, c];
    return c;
  }

  @override
  Future<void> acceptChallenge(String challengeId) async {
    _db.challenges = [
      for (final c in _db.challenges)
        c.id == challengeId ? c.copyWith(status: ChallengeStatus.accepted) : c,
    ];
  }

  @override
  Future<void> declineChallenge(String challengeId, {String? reason}) async {
    _db.challenges = _db.challenges.where((c) => c.id != challengeId).toList();
  }

  @override
  Future<void> cancelChallenge(String challengeId) async {
    _db.challenges = _db.challenges.where((c) => c.id != challengeId).toList();
  }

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
    final c = _db.challenges.firstWhere((x) => x.id == challengeId);
    final m = MatchRecord(
      id: _db.nextId(),
      opponentId: c.opponentId,
      mine: mine,
      theirs: theirs,
      format: c.format,
      frames: c.frames,
      clubId: c.clubId,
      highBreak: highBreak,
      when: 'Just now',
      status: MatchStatus.awaiting,
    );
    _db.matches = [m, ..._db.matches];
    _db.challenges = _db.challenges.where((x) => x.id != challengeId).toList();
    return m;
  }

  @override
  Future<MatchRecord> confirmResult(String matchId) async {
    final m = _db.matches.firstWhere((x) => x.id == matchId);
    return _db.applyConfirmedResult(m);
  }

  /// As in the prototype: the disputed result is taken off the list, and the
  /// players enter the score again.
  @override
  Future<void> disputeResult(String matchId, {String? reason}) async {
    _db.matches = _db.matches.where((m) => m.id != matchId).toList();
  }

  @override
  Future<MatchRecord> simulateOpponentConfirm(String matchId) async {
    final m = _db.matches.firstWhere((x) => x.id == matchId);
    return _db.applyConfirmedResult(m);
  }
}

class MockFeedRepository implements FeedRepository {
  MockFeedRepository(this._db);

  final MockDatabase _db;

  Post _byId(String id) => _db.posts.firstWhere((p) => p.id == id);

  void _replace(Post post) {
    _db.posts = [for (final p in _db.posts) p.id == post.id ? post : p];
  }

  @override
  Future<List<Post>> posts() async => List.unmodifiable(_db.posts);

  @override
  Future<List<Comment>> comments(String postId) async =>
      List.unmodifiable(_byId(postId).comments);

  @override
  Future<void> toggleLike(String postId) async {
    final p = _byId(postId);
    _replace(p.copyWith(liked: !p.liked, likes: p.likes + (p.liked ? -1 : 1)));
  }

  @override
  Future<void> addComment(String postId, String text) async {
    final p = _byId(postId);
    _replace(
      p.copyWith(
        comments: [
          ...p.comments,
          Comment(byId: Person.meId, text: text),
        ],
      ),
    );
  }

  @override
  Future<void> createPost({
    required PostKind kind,
    required String text,
    int breakValue = 0,
    PostAudience audience = PostAudience.friends,
  }) async {
    final trimmed = text.trim();
    final post = Post(
      id: _db.nextId(),
      authorId: Person.meId,
      clubId: '1',
      when: 'Now',
      kind: kind,
      breakValue: breakValue,
      text: trimmed.isEmpty ? '$breakValue break today.' : trimmed,
    );
    _db.posts = [post, ..._db.posts];
  }

  @override
  Future<void> shareResult(String matchId) async {
    final m = _db.matches.firstWhere((x) => x.id == matchId);
    final post = Post(
      id: _db.nextId(),
      authorId: Person.meId,
      clubId: m.clubId,
      when: 'Now',
      kind: PostKind.result,
      opponentId: m.opponentId,
      scoreMine: m.mine,
      scoreTheirs: m.theirs,
      format: m.format,
      highBreak: m.highBreak,
      text: m.won ? 'Good win.' : 'Lost this one. Rematch?',
    );
    _db.posts = [post, ..._db.posts];
  }

  @override
  Future<void> deletePost(String postId) async {
    _db.posts = _db.posts.where((p) => p.id != postId).toList();
  }

  @override
  Future<void> hidePost(String postId) async {
    _db.posts = _db.posts.where((p) => p.id != postId).toList();
  }

  @override
  Future<void> report({
    required String targetId,
    required String reason,
  }) async {}
}

class MockClubsRepository implements ClubsRepository {
  MockClubsRepository(this._db);

  final MockDatabase _db;

  @override
  Future<List<Club>> clubs() async => List.unmodifiable(_db.clubs);

  /// The sample clubs list their members, friends or not, as the prototype
  /// shows them.
  @override
  Future<List<String>> membersAmong(String clubId, List<String> ids) async =>
      _db.clubs.where((c) => c.id == clubId).firstOrNull?.memberIds ?? const [];

  @override
  Future<void> toggleJoin(String clubId) async {
    _db.clubs = [
      for (final c in _db.clubs)
        c.id == clubId ? c.copyWith(joined: !c.joined) : c,
    ];
  }

  @override
  Future<void> suggest({
    required String name,
    required String area,
    required String city,
    String ownerPhone = '',
  }) async {}
}

class MockProsRepository implements ProsRepository {
  MockProsRepository(this._db);

  final MockDatabase _db;

  @override
  Future<List<ProPlayer>> pros() async => List.unmodifiable(_db.pros);

  @override
  Future<Set<String>> followedIds() async => Set.of(_db.followedPros);

  @override
  Future<void> toggleFollow(String proId) async {
    if (!_db.followedPros.remove(proId)) _db.followedPros.add(proId);
  }
}
