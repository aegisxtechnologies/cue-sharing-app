import 'package:flutter/painting.dart';

import '../models/app_notification.dart';
import '../models/challenge.dart';
import '../models/club.dart';
import '../models/match_record.dart';
import '../models/person.dart';
import '../models/post.dart';
import '../models/pro_player.dart';
import 'elo.dart';

/// In-memory state shared by every mock repository.
///
/// All names, clubs and ratings below are invented sample data from the
/// prototype. The only real names are the six Pakistan pros, who come from
/// news reports (January 2026).
class MockDatabase {
  MockDatabase() {
    people = {for (final p in _seedPeople()) p.id: p};
    clubs = _seedClubs();
    pros = _seedPros();
    posts = _seedPosts();
    challenges = _seedChallenges();
    matches = _seedMatches();
    notifications = _seedNotifications();
  }

  late Map<String, Person> people;
  late List<Club> clubs;
  late List<ProPlayer> pros;
  late List<Post> posts;
  late List<Challenge> challenges;
  late List<MatchRecord> matches;
  late List<AppNotification> notifications;

  final Set<String> followedPros = {};
  NotificationPrefs notificationPrefs = const NotificationPrefs();
  ChallengeAudience challengeAudience = ChallengeAudience.friends;

  int _next = 100;

  String nextId() => '${_next++}';

  Person get me => people[Person.meId]!;

  Person requirePerson(String id) {
    final p = people[id];
    if (p == null) throw StateError('No person with id $id');
    return p;
  }

  void putPerson(Person p) => people[p.id] = p;

  Club requireClub(String id) => clubs.firstWhere((c) => c.id == id);

  bool hasSelectedStartingRating = false;

  /// Mirrors `applyResult` in the prototype. Elo-style with K = 24.
  /// In production a Cloud Function does this after both players confirm.
  MatchRecord applyConfirmedResult(MatchRecord m) {
    final opponent = requirePerson(m.opponentId);
    final delta = eloDelta(
      rating: me.rating,
      opponentRating: opponent.rating,
      won: m.won,
    );
    putPerson(me.copyWith(rating: me.rating + delta));
    putPerson(opponent.copyWith(rating: opponent.rating - delta));
    final done = m.copyWith(
      status: MatchStatus.confirmed,
      delta: delta,
      when: 'Just now',
    );
    matches = [for (final x in matches) x.id == m.id ? done : x];
    return done;
  }
}

List<Person> _seedPeople() => const [
  Person(
    id: Person.meId,
    name: 'Abdullah Khan',
    handle: 'abdullah',
    city: 'Karachi',
    rating: kStartRating,
    color: Color(0xFF2FCB5E),
    relation: Relation.me,
  ),
  Person(
    id: Person.cueUpId,
    name: 'CueUp',
    handle: 'cueup',
    city: '',
    rating: 0,
    color: Color(0xFF2FCB5E),
  ),
  Person(
    id: '1',
    name: 'Hamza Ali',
    handle: 'hamza.ali',
    city: 'Lahore',
    rating: 1310,
    color: Color(0xFFF2C14E),
    relation: Relation.friend,
  ),
  Person(
    id: '2',
    name: 'Usman Tariq',
    handle: 'usman.t',
    city: 'Karachi',
    rating: 1255,
    color: Color(0xFFE8604C),
    relation: Relation.friend,
  ),
  Person(
    id: '3',
    name: 'Bilal Ahmed',
    handle: 'bilal.ahmed',
    city: 'Islamabad',
    rating: 1180,
    color: Color(0xFF86B7F2),
    relation: Relation.friend,
  ),
  Person(
    id: '4',
    name: 'Zain Malik',
    handle: 'zain.m',
    city: 'Karachi',
    rating: 1120,
    color: Color(0xFFB58AE8),
    relation: Relation.friend,
  ),
  Person(
    id: '5',
    name: 'Fahad Khan',
    handle: 'fahad.k',
    city: 'Peshawar',
    rating: 1075,
    color: Color(0xFF6FD6A0),
    relation: Relation.friend,
  ),
  Person(
    id: '6',
    name: 'Saad Raza',
    handle: 'saad.raza',
    city: 'Karachi',
    rating: 1150,
    color: Color(0xFFF2C14E),
    relation: Relation.incoming,
  ),
  Person(
    id: '7',
    name: 'Ahsan Iqbal',
    handle: 'ahsan.i',
    city: 'Lahore',
    rating: 1095,
    color: Color(0xFFE8604C),
  ),
  Person(
    id: '8',
    name: 'Hassan Javed',
    handle: 'hassan.j',
    city: 'Karachi',
    rating: 1010,
    color: Color(0xFF86B7F2),
    relation: Relation.blocked,
  ),
  Person(
    id: '9',
    name: 'Daniyal Sheikh',
    handle: 'daniyal.s',
    city: 'Karachi',
    rating: 1135,
    color: Color(0xFFB58AE8),
  ),
];

List<Club> _seedClubs() => const [
  Club(
    id: '1',
    name: 'Crystal Cue Club',
    area: 'DHA Phase 6',
    city: 'Karachi',
    tables: 6,
    hours: '12 PM to 1 AM',
    members: 97,
    joined: true,
    about: 'Six snooker tables, a quiet back room and open play every evening.',
    memberIds: ['2', '4', '9'],
  ),
  Club(
    id: '2',
    name: 'Baize & Chalk',
    area: 'Gulberg III',
    city: 'Lahore',
    tables: 8,
    hours: '2 PM to 2 AM',
    members: 142,
    about: 'Eight full-size tables. Busy on weekends, so book a table early.',
    memberIds: ['1', '7'],
  ),
  Club(
    id: '3',
    name: 'Margalla Cue Zone',
    area: 'F-10 Markaz',
    city: 'Islamabad',
    tables: 5,
    hours: '3 PM to 12 AM',
    members: 64,
    about: 'A relaxed club with five tables and a friendly regular crowd.',
    memberIds: ['3'],
  ),
  Club(
    id: '4',
    name: 'Pindi Frame Masters',
    area: 'Saddar',
    city: 'Rawalpindi',
    tables: 4,
    hours: '2 PM to 1 AM',
    members: 51,
    about: 'Four tables in the middle of Saddar. Known for its weekly knockout nights.',
  ),
  Club(
    id: '5',
    name: 'Cue Kings',
    area: 'Clifton Block 5',
    city: 'Karachi',
    tables: 6,
    hours: '1 PM to 2 AM',
    members: 88,
    about: 'Six tables close to Clifton. Good for late games.',
    memberIds: ['2'],
  ),
];

List<ProPlayer> _seedPros() => const [
  ProPlayer(
    id: '1',
    name: 'Mohammad Asif',
    city: '',
    tag: 'National champion, Jan 2026',
    color: Color(0xFFF2C14E),
    bio: 'Won the 50th NBP National Snooker Championship in January 2026, beating Rana Irfan 6–3 in the final. It was a record fifth national title. He is a three-time IBSF world champion and leads Pakistan at the Asian Championship in Doha.',
    source: 'Dawn, 22 and 25 Jan 2026',
  ),
  ProPlayer(
    id: '2',
    name: 'Rana Irfan Mahmood',
    city: 'Punjab',
    tag: 'National runner-up, Jan 2026',
    color: Color(0xFFE8604C),
    bio: 'Came back from three frames down to beat Asjad Iqbal 5–4 in the 2026 semi-final, then lost the final to Asif. Named in Pakistan’s Asian Championship squad.',
    source: 'Dawn, 22 and 25 Jan 2026',
  ),
  ProPlayer(
    id: '3',
    name: 'Asjad Iqbal',
    city: 'Sargodha',
    tag: 'Former national champion',
    color: Color(0xFF86B7F2),
    bio: 'Won his first national title at the 48th NBP championship, 7–6 against Awaisullah Munir. He played on the professional tour from 2022 to 2024.',
    source: 'Pakistan Observer, Wikipedia',
  ),
  ProPlayer(
    id: '4',
    name: 'Shahid Aftab',
    city: '',
    tag: 'Defending champion entering 2026',
    color: Color(0xFFB58AE8),
    bio: 'Entered the 2026 national championship as the defending champion.',
    source: 'Business Recorder, 13 Jan 2026',
  ),
  ProPlayer(
    id: '5',
    name: 'Awaisullah Munir',
    city: 'Punjab',
    tag: 'National finalist',
    color: Color(0xFF6FD6A0),
    bio: 'Runner-up at the 48th national championship, losing 7–6 to Asjad Iqbal.',
    source: 'Pakistan Observer',
  ),
  ProPlayer(
    id: '6',
    name: 'Babar Masih',
    city: 'Rawalpindi',
    tag: 'Former national No. 1',
    color: Color(0xFFF2C14E),
    bio: 'Rawalpindi-based cueist who has topped the national rankings and won IBSF team gold.',
    source: 'Dawn, 2016 and 2017',
  ),
];

List<Post> _seedPosts() => const [
  Post(
    id: '1',
    authorId: '3',
    clubId: '3',
    when: '1h',
    kind: PostKind.breakScore,
    breakValue: 101,
    text: 'First century in months. 101 clear, and I’m not sorry.',
    likes: 24,
    comments: [
      Comment(byId: '1', text: 'Shabash yaar!'),
      Comment(byId: '2', text: 'Next time I’m beating that.'),
    ],
  ),
  Post(
    id: '2',
    authorId: '1',
    clubId: '2',
    when: '3h',
    kind: PostKind.text,
    text: 'Anyone in Lahore up for 15 reds this weekend? Name a time.',
    likes: 11,
  ),
  Post(
    id: '3',
    authorId: '2',
    clubId: '1',
    when: 'Yesterday',
    kind: PostKind.result,
    opponentId: Person.meId,
    scoreMine: 2,
    scoreTheirs: 1,
    format: '6 reds',
    text: 'Close one. Rematch soon?',
    likes: 18,
    comments: [Comment(byId: Person.meId, text: 'Rematch tonight.')],
  ),
  Post(
    id: '4',
    authorId: Person.cueUpId,
    when: '2d',
    kind: PostKind.text,
    text: 'The 50th National Snooker Championship ended with Mohammad Asif beating Rana Irfan 6–3 for a record fifth national title.',
    likes: 62,
  ),
];

List<Challenge> _seedChallenges() => const [
  Challenge(
    id: '1',
    opponentId: '1',
    direction: ChallengeDirection.incoming,
    status: ChallengeStatus.pending,
    format: '15 reds',
    frames: 3,
    clubId: '2',
    when: 'Saturday, 9 PM',
    message: 'Revenge match? Same table as last time.',
  ),
  Challenge(
    id: '2',
    opponentId: '2',
    direction: ChallengeDirection.outgoing,
    status: ChallengeStatus.accepted,
    format: '6 reds',
    frames: 3,
    clubId: '1',
    when: 'Tonight, 8 PM',
  ),
];

List<MatchRecord> _seedMatches() => const [
  MatchRecord(
    id: '1',
    opponentId: '1',
    mine: 3,
    theirs: 1,
    format: '15 reds',
    frames: 3,
    clubId: '1',
    highBreak: 68,
    when: '3 days ago',
    status: MatchStatus.confirmed,
    delta: 11,
  ),
  MatchRecord(
    id: '2',
    opponentId: '2',
    mine: 1,
    theirs: 2,
    format: '6 reds',
    frames: 3,
    clubId: '1',
    highBreak: 34,
    when: '5 days ago',
    status: MatchStatus.confirmed,
    delta: -9,
  ),
  MatchRecord(
    id: '3',
    opponentId: '3',
    mine: 2,
    theirs: 0,
    format: '15 reds',
    frames: 3,
    clubId: '3',
    highBreak: 101,
    when: '1 week ago',
    status: MatchStatus.confirmed,
    delta: 14,
  ),
  MatchRecord(
    id: '4',
    opponentId: '1',
    mine: 1,
    theirs: 3,
    format: '15 reds',
    frames: 5,
    clubId: '2',
    highBreak: 45,
    when: '2 weeks ago',
    status: MatchStatus.confirmed,
    delta: -13,
  ),
  MatchRecord(
    id: '5',
    opponentId: '4',
    mine: 3,
    theirs: 0,
    format: '10 reds',
    frames: 5,
    clubId: '1',
    highBreak: 57,
    when: '3 weeks ago',
    status: MatchStatus.confirmed,
    delta: 8,
  ),
  MatchRecord(
    id: '6',
    opponentId: '3',
    mine: 1,
    theirs: 2,
    format: '15 reds',
    frames: 3,
    clubId: '3',
    highBreak: 29,
    when: 'Today',
    status: MatchStatus.toConfirm,
  ),
];

List<AppNotification> _seedNotifications() => const [
  AppNotification(
    id: '1',
    kind: NotificationKind.challenge,
    actor: 'Hamza Ali',
    text: ' challenged you to 15 reds.',
    when: '20m',
    target: NotificationTarget.challengeIncoming,
    targetId: '1',
    unread: true,
  ),
  AppNotification(
    id: '2',
    kind: NotificationKind.result,
    actor: 'Bilal Ahmed',
    text: ' entered a result. Confirm it.',
    when: '1h',
    target: NotificationTarget.confirmResult,
    targetId: '6',
    unread: true,
  ),
  AppNotification(
    id: '3',
    kind: NotificationKind.friendRequest,
    actor: 'Saad Raza',
    text: ' sent you a friend request.',
    when: '3h',
    target: NotificationTarget.friendRequests,
    unread: true,
  ),
  AppNotification(
    id: '4',
    kind: NotificationKind.shabash,
    actor: 'Usman Tariq',
    text: ' and 17 others gave Shabash to your result.',
    when: 'Yesterday',
    target: NotificationTarget.feed,
  ),
  AppNotification(
    id: '5',
    kind: NotificationKind.club,
    actor: 'Cue Kings',
    text: ' is a new club near you in Karachi.',
    when: '2d',
    target: NotificationTarget.clubDetail,
    targetId: '5',
  ),
];
