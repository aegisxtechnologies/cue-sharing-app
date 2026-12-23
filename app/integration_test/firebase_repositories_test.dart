// Runs the Firebase repositories against the local Firebase emulators.
//
// 1. Start the emulators (from firebase/):  see firebase/README.md
// 2. Start an Android emulator, then from app/:
//      flutter test integration_test/firebase_repositories_test.dart \
//        --dart-define=USE_FIREBASE=true \
//        --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2
//
// No Firebase project and no secrets are needed.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cueup/data/firebase/firebase_auth_repository.dart';
import 'package:cueup/data/firebase/firebase_bootstrap.dart';
import 'package:cueup/data/firebase/firebase_clubs_repository.dart';
import 'package:cueup/data/firebase/firebase_feed_repository.dart';
import 'package:cueup/data/firebase/firebase_friends_repository.dart';
import 'package:cueup/data/firebase/firebase_moderation_repository.dart';
import 'package:cueup/data/firebase/firebase_play_repository.dart';
import 'package:cueup/data/firebase/firebase_profile_repository.dart';
import 'package:cueup/data/firebase/firebase_pros_repository.dart';
import 'package:cueup/data/firebase/firebase_services.dart';
import 'package:cueup/data/models/app_notification.dart';
import 'package:cueup/data/models/challenge.dart';
import 'package:cueup/data/models/match_record.dart';
import 'package:cueup/data/models/person.dart';
import 'package:cueup/data/models/post.dart';
import 'package:cueup/data/repositories/app_exception.dart';
import 'package:cueup/data/repositories/feed_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _project = 'demo-cueup';

Future<Map<String, dynamic>> _getJson(String url) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(Uri.parse(url));
    final response = await request.close();
    return jsonDecode(await utf8.decoder.bind(response).join())
        as Map<String, dynamic>;
  } finally {
    client.close();
  }
}

/// Writes a document as the emulator's admin (bypasses the rules), the way
/// staff would add clubs and pros.
Future<void> _seed(String path, Map<String, Object> fields) async {
  final client = HttpClient();
  try {
    final url =
        'http://$kEmulatorHost:8080/v1/projects/$_project/databases/(default)/documents/$path';
    final request = await client.patchUrl(Uri.parse(url));
    request.headers
      ..set('Authorization', 'Bearer owner')
      ..contentType = ContentType.json;
    request.write(
      jsonEncode({
        'fields': {
          for (final e in fields.entries)
            e.key: e.value is int
                ? {'integerValue': '${e.value}'}
                : e.value is DateTime
                ? {
                    'timestampValue': (e.value as DateTime)
                        .toUtc()
                        .toIso8601String(),
                  }
                : {'stringValue': e.value},
        },
      }),
    );
    final response = await request.close();
    await response.drain<void>();
    expect(response.statusCode, 200, reason: 'seeding $path');
  } finally {
    client.close();
  }
}

/// Pretends [uid]'s last action of this [kind] was a minute ago, so the
/// cooldown the rules enforce (see firestore.rules) is over. The tests act
/// much faster than a player would.
Future<void> _cool(String uid, String kind) => _seed(
  'users/$uid/limits/$kind',
  {'at': DateTime.now().subtract(const Duration(minutes: 1)), 'ref': 'old'},
);

Future<void> _eventually(
  Future<bool> Function() check, {
  String reason = '',
}) async {
  for (var i = 0; i < 40; i++) {
    if (await check()) return;
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
  fail('Timed out. $reason');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FirebaseServices fb;
  late FirebaseAuthRepository auth;
  late FirebaseProfileRepository profile;
  late FirebaseFriendsRepository friends;
  late FirebasePlayRepository play;
  late FirebaseFeedRepository feed;
  late FirebaseClubsRepository clubs;
  late FirebaseProsRepository pros;
  late FirebaseModerationRepository moderation;

  final run = (DateTime.now().microsecondsSinceEpoch % 1000000)
      .toString()
      .padLeft(6, '0');
  // Phone sign-in is tested once, below. The Android SDK reuses a cached code
  // when the same number asks again within a minute, so to switch between the
  // two players quickly the other tests use email accounts that exist only in
  // the emulator. The repositories under test do not care how a player signed
  // in.
  const phoneA = 'ali';
  const phoneB = 'bob';
  late String uidA;
  late String uidB;

  Future<void> signIn(String who) async {
    await fb.auth.signOut();
    final email = '$who$run@example.test';
    try {
      await fb.auth.signInWithEmailAndPassword(
        email: email,
        password: 'password123',
      );
    } on FirebaseAuthException {
      await fb.auth.createUserWithEmailAndPassword(
        email: email,
        password: 'password123',
      );
    }
  }

  setUpAll(() async {
    expect(kUseFirebase, isTrue, reason: 'run with USE_FIREBASE=true');
    expect(kEmulatorHost, isNotEmpty, reason: 'set FIREBASE_EMULATOR_HOST');
    await initFirebase();
    // The phone may still be signed in from using the app by hand (the test
    // app installs over it and keeps the saved sign-in). Start signed out.
    await FirebaseAuth.instance.signOut();
    fb = FirebaseServices();
    auth = FirebaseAuthRepository(fb);
    profile = FirebaseProfileRepository(fb);
    friends = FirebaseFriendsRepository(fb);
    play = FirebasePlayRepository(fb);
    feed = FirebaseFeedRepository(fb);
    clubs = FirebaseClubsRepository(fb);
    pros = FirebaseProsRepository(fb);
    moderation = FirebaseModerationRepository(fb);

    await _seed('clubs/c$run', {
      'name': 'Test Club',
      'area': 'Gulberg',
      'city': 'Lahore',
      'tables': 6,
      'hours': '12 PM to 2 AM',
      'about': 'Sample club for tests.',
    });
    await _seed('proPlayers/p$run', {
      'name': 'Test Pro',
      'city': 'Lahore',
      'tag': 'Sample',
      'bio': 'Sample pro for tests.',
      'source': 'Sample',
    });
  });

  test('phone sign-in: a wrong code is refused, the right one signs in', () async {
    final digits = '301${run}9';
    await auth.sendOtp(digits);
    expect(await auth.verifyOtp('000000'), isFalse);
    expect(auth.isSignedIn, isFalse);

    final codes = await _getJson(
      'http://$kEmulatorHost:9099/emulator/v1/projects/$_project/verificationCodes',
    );
    final mine = (codes['verificationCodes'] as List).lastWhere(
      (c) => (c as Map)['phoneNumber'] == '+92$digits',
    ) as Map;
    expect(await auth.verifyOtp(mine['code'] as String), isTrue);
    expect(auth.isSignedIn, isTrue);
    expect(fb.auth.currentUser!.phoneNumber, '+92$digits');
    await auth.signOut();
    expect(auth.isSignedIn, isFalse);
  });

  test('sign in, set up two profiles', () async {
    await signIn(phoneA);
    expect(auth.isSignedIn, isTrue);
    uidA = fb.uid;
    // The missing-document placeholder is only used before profile setup.
    expect((await profile.me()).rating, 1200);
    final a = await profile.updateMe(
      name: 'Test Ali',
      handle: 'ali$run',
      city: 'Lahore',
      startingRating: StartingRating.intermediate,
    );
    expect(a.name, 'Test Ali');
    expect(a.id, Person.meId);
    expect(a.rating, 600);
    final edited = await profile.updateMe(
      startingRating: StartingRating.shotmaker,
    );
    expect(edited.rating, 600);

    await signIn(phoneB);
    uidB = fb.uid;
    await profile.updateMe(
      name: 'Test Bob',
      handle: 'bob$run',
      city: 'Karachi',
      startingRating: StartingRating.intermediate,
    );
    expect((await profile.me()).name, 'Test Bob');
  });

  test('usernames are unique, and changing one releases the old one', () async {
    // Bob is signed in. Ali already has this username.
    expect(await profile.isUsernameFree('ali$run'), isFalse);
    expect(await profile.isUsernameFree('Ali$run '), isFalse); // other letters
    await expectLater(
      profile.updateMe(handle: 'ali$run'),
      throwsA(isA<AppException>()),
    );
    expect((await profile.me()).handle, 'bob$run');

    // His own is free for him, and a change frees the old one.
    expect(await profile.isUsernameFree('bob$run'), isTrue);
    await profile.updateMe(handle: 'bobby$run');
    expect((await profile.me()).handle, 'bobby$run');
    expect(await profile.isUsernameFree('bob$run'), isTrue);
    await profile.updateMe(handle: 'bob$run');
    expect((await profile.me()).handle, 'bob$run');
  });

  test('friend request, accept, search', () async {
    // Bob is signed in.
    final found = await friends.search('ali$run');
    expect(found.map((p) => p.name), ['Test Ali']);
    await friends.sendRequest(uidA);
    expect(
      (await friends.search('ali$run')).single.relation,
      Relation.requested,
    );

    await signIn(phoneA);
    final incoming = await friends.incomingRequests();
    expect(incoming.single.name, 'Test Bob');
    await friends.acceptRequest(uidB);
    final list = await friends.friends();
    expect(list.single.name, 'Test Bob');
    expect(list.single.relation, Relation.friend);
    expect((await friends.person(uidB))!.isFriend, isTrue);
    expect((await friends.person(Person.meId))!.isMe, isTrue);
  });

  late String challengeId;
  late String matchId;

  test(
    'challenge, accept, result waits, opponent confirms, rating moves',
    () async {
      // Bob has the app open on another phone: a second Firebase app signed
      // in as Bob, listening for new notifications the way the app does.
      final bobPhone = await Firebase.initializeApp(
        name: 'bob$run',
        options: Firebase.app().options,
      );
      final bobAuth = FirebaseAuth.instanceFor(app: bobPhone);
      await bobAuth.useAuthEmulator(kEmulatorHost, 9099);
      final bobDb = FirebaseFirestore.instanceFor(app: bobPhone)
        ..useFirestoreEmulator(kEmulatorHost, 8080);
      await bobAuth.signInWithEmailAndPassword(
        email: '$phoneB$run@example.test',
        password: 'password123',
      );
      final bobHears = FirebaseProfileRepository(
        FirebaseServices(auth: bobAuth, db: bobDb),
      ).newNotifications();
      final heard = bobHears.first;
      // What was already there is not news. Give the listener time to see it.
      await Future<void>.delayed(const Duration(seconds: 3));

      // Ali is signed in.
      final created = await play.createChallenge(
        ChallengeDraft(opponentId: uidB, clubId: 'c$run'),
      );
      expect(
        await heard.timeout(const Duration(seconds: 20)),
        NotificationKind.challenge,
      );
      await bobAuth.signOut();
      await bobPhone.delete();
      challengeId = created.id;
      expect(created.direction, ChallengeDirection.outgoing);

      await signIn(phoneB);
      final incoming = (await play.challenges()).single;
      expect(incoming.direction, ChallengeDirection.incoming);
      expect(incoming.isIncomingPending, isTrue);
      await play.acceptChallenge(challengeId);
      expect((await play.challenges()).single.status, ChallengeStatus.accepted);

      // Bob's notification from the challenge trigger.
      await _eventually(
        () async => (await profile.notifications()).any(
          (n) => n.text.contains('challenged you'),
        ),
        reason: 'challenge notification',
      );

      await signIn(phoneA);
      final entered = await play.submitResult(
        challengeId: challengeId,
        mine: 3,
        theirs: 1,
        highBreak: 40,
      );
      matchId = entered.id;
      expect(entered.status, MatchStatus.awaiting);
      // Entering a result does not move the rating.
      expect((await profile.me()).rating, 600);
      expect(await play.challenges(), isEmpty);

      await signIn(phoneB);
      final waiting = (await play.matches()).single;
      expect(waiting.status, MatchStatus.toConfirm);
      expect(waiting.mine, 1);
      expect(waiting.theirs, 3);
      expect((await profile.me()).rating, 600);

      final confirmed = await play.confirmResult(matchId);
      expect(confirmed.status, MatchStatus.confirmed);
      expect(confirmed.delta, -12);
      expect((await profile.me()).rating, 588);
      // Totals come from the profile (kept by confirmMatch).
      final bobStats = await play.stats();
      expect(bobStats.played, 1);
      expect(bobStats.won, 0);
      expect(bobStats.bestBreak, 40);
      expect((await play.headToHead(uidA)).lost, 1);

      await signIn(phoneA);
      final mine = (await play.matches()).single;
      expect(mine.isConfirmed, isTrue);
      expect(mine.won, isTrue);
      expect(mine.delta, 12);
      expect((await profile.me()).rating, 612);
      final aliStats = await play.stats();
      expect(aliStats.won, 1);
      expect(aliStats.bestBreak, 40);
      final h2h = await play.headToHead(uidB);
      expect((h2h.won, h2h.lost), (1, 0));

      await _eventually(
        () async => (await profile.notifications()).any(
          (n) => n.text.contains('confirmed your result'),
        ),
        reason: 'confirmation notification',
      );
    },
  );

  test('a player cannot confirm their own result', () async {
    await signIn(phoneA);
    await _cool(uidA, 'challenge');
    final c = await play.createChallenge(
      ChallengeDraft(opponentId: uidB, clubId: 'c$run'),
    );
    // A result needs an accepted challenge.
    await signIn(phoneB);
    await play.acceptChallenge(c.id);
    await signIn(phoneA);
    final m = await play.submitResult(
      challengeId: c.id,
      mine: 2,
      theirs: 1,
      highBreak: 10,
    );
    await expectLater(play.confirmResult(m.id), throwsA(anything));
    // Dispute from the opponent leaves the rating alone.
    await signIn(phoneB);
    await play.disputeResult(m.id, reason: 'Wrong frame count');
    // The result is taken back and the match is upcoming again, so either
    // player can enter the score again.
    expect((await play.matches()).any((x) => x.id == m.id), isFalse);
    final again = (await play.challenges()).firstWhere((x) => x.id == c.id);
    expect(again.status, ChallengeStatus.accepted);
    expect((await profile.me()).rating, 588);

    // The player who entered it is told why.
    await signIn(phoneA);
    await _eventually(
      () async => (await profile.notifications()).any(
        (n) => n.text.contains('disputed your result: wrong frame count'),
      ),
      reason: 'dispute notification',
    );
    // Re-entering works.
    final redo = await play.submitResult(
      challengeId: c.id,
      mine: 2,
      theirs: 0,
      highBreak: 0,
    );
    expect(redo.status, MatchStatus.awaiting);
    await signIn(phoneB);
  });

  test('a declined or cancelled challenge tells the other player', () async {
    // Bob is signed in.
    await signIn(phoneA);
    await _cool(uidA, 'challenge');
    final c = await play.createChallenge(
      ChallengeDraft(opponentId: uidB, clubId: 'c$run'),
    );
    await signIn(phoneB);
    await play.declineChallenge(c.id, reason: 'Busy this week');

    await _cool(uidB, 'challenge');
    final c2 = await play.createChallenge(
      ChallengeDraft(opponentId: uidA, clubId: 'c$run'),
    );
    await play.cancelChallenge(c2.id);

    await signIn(phoneA);
    await _eventually(
      () async => (await profile.notifications()).any(
        (n) => n.text.contains('declined your challenge. Busy this week.'),
      ),
      reason: 'decline notification',
    );
    await _eventually(
      () async => (await profile.notifications()).any(
        (n) => n.text.contains('cancelled your match'),
      ),
      reason: 'cancel notification',
    );
    await signIn(phoneB);
  });

  test('feed: post, shabash, comment, friend sees it, hide, report', () async {
    await signIn(phoneA);
    await _cool(uidA, 'post');
    await feed.createPost(kind: PostKind.text, text: 'Anyone for 15 reds?');
    await _cool(uidA, 'post');
    await feed.shareResult(matchId);
    var posts = await feed.posts();
    final post = posts.firstWhere((p) => p.text == 'Anyone for 15 reds?');
    expect(post.authorId, Person.meId);
    expect(posts.any((p) => p.kind == PostKind.result), isTrue);

    await feed.toggleLike(post.id);
    await feed.addComment(post.id, 'Name a time.');
    posts = await feed.posts();
    final liked = posts.firstWhere((p) => p.id == post.id);
    expect(liked.liked, isTrue);
    expect(liked.likes, 1);
    expect(liked.commentCount, 1);
    expect((await feed.comments(post.id)).single.text, 'Name a time.');

    await signIn(phoneB);
    posts = await feed.posts();
    final seen = posts.firstWhere((p) => p.id == post.id);
    expect(seen.authorId, uidA);
    expect(seen.liked, isFalse);
    await feed.report(targetId: post.id, reason: 'Betting or gambling');
    await feed.hidePost(post.id);
    expect((await feed.posts()).any((p) => p.id == post.id), isFalse);

    await signIn(phoneA);
    await feed.deletePost(post.id);
    expect((await feed.posts()).any((p) => p.id == post.id), isFalse);
  });

  test('clubs and pros', () async {
    final before = (await clubs.clubs()).firstWhere((c) => c.id == 'c$run');
    expect(before.joined, isFalse);
    await clubs.toggleJoin(before.id);
    final after = (await clubs.clubs()).firstWhere((c) => c.id == before.id);
    expect(after.joined, isTrue);
    expect(after.members, before.members);
    expect(await clubs.membersAmong(before.id, [Person.meId, 'nobody']), [
      Person.meId,
    ]);
    await clubs.suggest(name: 'New club', area: 'DHA', city: 'Karachi');

    final list = await pros.pros();
    expect(list.any((p) => p.id == 'p$run'), isTrue);
    await pros.toggleFollow('p$run');
    expect(await pros.followedIds(), contains('p$run'));
    await pros.toggleFollow('p$run');
    expect(await pros.followedIds(), isNot(contains('p$run')));
  });

  test('My clubs posts reach club members, friends see them once', () async {
    // Ali is already in the club from the test above. Cara joins it and Dan
    // does not. Neither is Ali's friend; Bob is.
    await signIn('cara');
    await profile.updateMe(
      name: 'Test Cara',
      handle: 'cara$run',
      city: 'Lahore',
      startingRating: StartingRating.beginner,
    );
    await clubs.toggleJoin('c$run');
    await signIn('dan');
    await profile.updateMe(
      name: 'Test Dan',
      handle: 'dan$run',
      city: 'Lahore',
      startingRating: StartingRating.shotmaker,
    );

    await signIn(phoneA);
    await _cool(uidA, 'post');
    await feed.createPost(
      kind: PostKind.text,
      text: 'Club night $run',
      audience: PostAudience.clubs,
    );
    await _cool(uidA, 'post');
    await feed.createPost(kind: PostKind.text, text: 'Friends only $run');

    Future<List<String>> texts() async => [
      for (final p in await feed.posts()) p.text,
    ];

    await signIn('cara');
    var seen = await texts();
    expect(seen, contains('Club night $run'));
    expect(seen, isNot(contains('Friends only $run')));

    await signIn('dan');
    seen = await texts();
    expect(seen, isNot(contains('Club night $run')));
    expect(seen, isNot(contains('Friends only $run')));

    // A friend who shares no club sees the club post once.
    await signIn(phoneB);
    seen = await texts();
    expect(seen.where((t) => t == 'Club night $run'), hasLength(1));
    expect(seen, contains('Friends only $run'));

    // The next test expects to start as Ali.
    await signIn(phoneA);
  });

  test('sending too fast is refused with a clear message', () async {
    // Ali is signed in and still a friend of Bob.
    await _cool(uidA, 'challenge');
    final draft = ChallengeDraft(opponentId: uidB, clubId: 'c$run');
    await play.createChallenge(draft);
    await expectLater(
      play.createChallenge(draft),
      throwsA(isA<AppException>()),
    );
    // Waiting out the cooldown (here by moving the stamp back) lets it through.
    await _cool(uidA, 'challenge');
    await play.createChallenge(draft);
  });

  test('settings, block and unblock', () async {
    final prefs = await profile.notificationPrefs();
    expect(prefs.challenges, isTrue);
    await profile.setNotificationPrefs(prefs.copyWith(challenges: false));
    expect((await profile.notificationPrefs()).challenges, isFalse);

    await profile.markAllNotificationsRead();
    expect((await profile.notifications()).any((n) => n.unread), isFalse);

    await friends.block(uidB);
    expect((await friends.blocked()).single.name, 'Test Bob');
    expect(await friends.friends(), isEmpty);
    await friends.unblock(uidB);
    expect(await friends.blocked(), isEmpty);
  });

  test('a moderator reviews a report and a club suggestion', () async {
    // Bob posts something and it gets reported.
    await signIn(phoneB);
    expect(await moderation.isModerator(), isFalse);
    await _cool(uidB, 'post');
    await feed.createPost(kind: PostKind.text, text: 'Bets tonight $run');
    final bad = (await feed.posts()).firstWhere(
      (p) => p.text == 'Bets tonight $run',
    );
    await _cool(uidB, 'report');
    await feed.report(targetId: bad.id, reason: 'Betting or gambling');

    // Ali is made a moderator in the console (here: seeded).
    await _seed('admins/$uidA', {'note': 'test moderator'});
    await signIn(phoneA);
    expect(await moderation.isModerator(), isTrue);
    final report = (await moderation.openReports()).firstWhere(
      (r) => r.targetId == bad.id,
    );
    expect(report.reason, 'Betting or gambling');
    expect(report.targetIsPost, isTrue);
    expect(report.targetText, contains('Bets tonight'));
    await moderation.removePost(report.targetId);
    await moderation.resolveReport(report.id);
    expect(
      (await moderation.openReports()).any((r) => r.id == report.id),
      isFalse,
    );

    // The club suggested in 'clubs and pros' becomes a club.
    final s = (await moderation.clubSuggestions()).firstWhere(
      (x) => x.name == 'New club',
    );
    await moderation.approveSuggestion(s);
    expect((await clubs.clubs()).any((c) => c.name == 'New club'), isTrue);
    expect(
      (await moderation.clubSuggestions()).any((x) => x.id == s.id),
      isFalse,
    );
  });

  test('a profile photo uploads and shows on the profile', () async {
    await signIn(phoneA);
    // The smallest thing that starts like a JPEG.
    await profile.setPhoto(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]));
    final me = await profile.me();
    expect(me.photoUrl, contains('avatars%2F$uidA%2Favatar.jpg'));
    // Something that is not an image is refused before it is sent.
    await expectLater(
      profile.setPhoto(Uint8List.fromList([1, 2, 3, 4])),
      throwsA(isA<AppException>()),
    );
  });

  test('delete account removes the profile', () async {
    await signIn(phoneB);
    await auth.deleteAccount();
    expect(auth.isSignedIn, isFalse);

    await signIn(phoneA);
    expect(await friends.person(uidB), isNull);
    expect(await play.matches(), isEmpty);
  });
}
