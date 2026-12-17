// Renders every screen to build/shots/<design name>.png at the design size
// (390 x 844 dp at 2x = 780 x 1688 px) so each can be set beside its PNG in
// screens/. A review tool, not a test of behaviour.
//
//   flutter test tool/render_screens_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cueup/app.dart';
import 'package:cueup/core/router/app_router.dart';
import 'package:cueup/core/router/routes.dart';
import 'package:cueup/data/models/person.dart';
import 'package:cueup/data/models/post.dart';
import 'package:cueup/features/feed/sheets/post_menu_own_sheet.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _key = GlobalKey();

/// `flutter test` draws every glyph as a block unless the fonts are loaded
/// by hand. This loads each family in the app's font manifest (Inter and the
/// icon fonts from the packages).
Future<void> _loadAppFonts() async {
  final manifest = json.decode(
    await rootBundle.loadString('FontManifest.json'),
  ) as List<dynamic>;
  for (final entry in manifest) {
    final family = (entry as Map<String, dynamic>)['family'] as String;
    final loader = FontLoader(family);
    for (final font in entry['fonts'] as List<dynamic>) {
      loader.addFont(
        rootBundle.load((font as Map<String, dynamic>)['asset'] as String),
      );
    }
    await loader.load();
  }
}

Future<void> _render(
  WidgetTester tester,
  String name,
  String location, {
  Future<void> Function(WidgetTester tester)? then,
}) async {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    RepaintBoundary(
      key: _key,
      child: ProviderScope(
        overrides: [
          routerProvider.overrideWithValue(
            buildRouter(initialLocation: location),
          ),
        ],
        child: const CueUpApp(),
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (then != null) {
    await then(tester);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  await tester.runAsync(() async {
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/shots/$name.png');
    await file.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });

  // Dispose the screen so timers (the splash) are cancelled.
  await tester.pumpWidget(const SizedBox());
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).first);
}

void main() {
  setUpAll(_loadAppFonts);

  final screens = <String, String>{
    '01-Start-splash': Routes.splash,
    '02-Start-welcome': Routes.welcome,
    '03-Start-otp': Routes.otp,
    '04-Start-otpError': Routes.otpError,
    '05-Start-profileSetup': Routes.profileSetup,
    '06-Start-pickClub': Routes.pickClub,
    '07-Start-findFriends': Routes.findFriends,
    '08-Feed-feed': Routes.feed,
    '09-Feed-feedEmpty': Routes.feedEmpty,
    '10-Feed-compose': Routes.compose,
    '11-Feed-postDetail': Routes.postDetail('3'),
    '15-Play-play': Routes.play,
    '16-Play-newChallenge1': Routes.newChallenge1,
    '17-Play-newChallenge2': Routes.newChallenge2,
    '18-Play-challengeSent': Routes.challengeSent,
    '19-Play-challengeIncoming': Routes.challengeIncoming('1'),
    '21-Play-matchUpcoming': Routes.matchUpcoming('2'),
    '23-Play-enterResult': Routes.enterResult('2'),
    '24-Play-resultPending': Routes.resultPending('6'),
    '25-Play-confirmResult': Routes.confirmResult('6'),
    '27-Play-resultConfirmed': Routes.resultConfirmed('1'),
    '28-Play-matches': Routes.matches,
    '29-Play-matchDetail': Routes.matchDetail('1'),
    '30-Friends-friends': Routes.friends,
    '31-Friends-addFriend': Routes.addFriend,
    '32-Friends-friendRequests': Routes.friendRequests,
    '33-Friends-friendProfile': Routes.friendProfile('1'),
    '35-Friends-leaderboard': Routes.leaderboard,
    '36-Clubs-clubs': Routes.clubs,
    '37-Clubs-clubDetail': Routes.clubDetail('1'),
    '38-Clubs-clubMembers': Routes.clubMembers('1'),
    '39-Clubs-suggestClub': Routes.suggestClub,
    '40-Pros-pros': Routes.pros,
    '41-Pros-proDetail': Routes.proDetail('1'),
    '42-Profile-me': Routes.me,
    '43-Profile-editProfile': Routes.editProfile,
    '44-Profile-notifications': Routes.notifications,
    '45-Profile-settings': Routes.settings,
    '46-Profile-notifSettings': Routes.notifSettings,
    '47-Profile-privacy': Routes.privacy,
    '48-Profile-blocked': Routes.blocked,
    '49-Profile-help': Routes.help,
    '52-States-noConnection': Routes.noConnection,
    '53-States-loading': Routes.loading,
  };

  for (final e in screens.entries) {
    testWidgets(e.key, (tester) => _render(tester, e.key, e.value));
  }

  // Sheets: open the screen, then tap the control that opens the sheet.
  testWidgets('20-Play-declineSheet', (tester) async {
    await _render(
      tester,
      '20-Play-declineSheet',
      Routes.challengeIncoming('1'),
      then: (t) => _tapText(t, 'Decline'),
    );
  });
  testWidgets('22-Play-cancelSheet', (tester) async {
    await _render(
      tester,
      '22-Play-cancelSheet',
      Routes.matchUpcoming('2'),
      then: (t) => _tapText(t, 'Cancel match'),
    );
  });
  testWidgets('26-Play-disputeSheet', (tester) async {
    await _render(
      tester,
      '26-Play-disputeSheet',
      Routes.confirmResult('6'),
      then: (t) => _tapText(t, 'Dispute'),
    );
  });
  Future<void> tapMore(WidgetTester t, int index) async {
    final finder = find.bySemanticsLabel('More options').at(index);
    await t.ensureVisible(finder);
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(finder, warnIfMissed: false);
  }

  testWidgets('12-Feed-postMenu', (tester) async {
    await _render(
      tester,
      '12-Feed-postMenu',
      Routes.feed,
      then: (t) => tapMore(t, 0),
    );
  });
  testWidgets('13-Feed-postMenuOwn', (tester) async {
    // The signed-in player's own post is the last one in the sample feed.
    await _render(
      tester,
      '13-Feed-postMenuOwn',
      Routes.feed,
      then: (t) async {
        // The sample feed has no post by me, so open the sheet directly.
        final context = t.element(find.byType(Scaffold).first);
        showPostMenuOwnSheet(
          context,
          post: const Post(
            id: 'own',
            authorId: Person.meId,
            when: 'now',
            kind: PostKind.text,
            text: 'Hello',
          ),
        );
      },
    );
  });
  testWidgets('14-Feed-report', (tester) async {
    await _render(
      tester,
      '14-Feed-report',
      Routes.feed,
      then: (t) async {
        await tapMore(t, 0);
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        await _tapText(t, 'Report post');
      },
    );
  });
  testWidgets('34-Friends-userMenu', (tester) async {
    await _render(
      tester,
      '34-Friends-userMenu',
      Routes.friendProfile('1'),
      then: (t) => tapMore(t, 0),
    );
  });
  testWidgets('50-Profile-signOutSheet', (tester) async {
    await _render(
      tester,
      '50-Profile-signOutSheet',
      Routes.settings,
      then: (t) => _tapText(t, 'Sign out'),
    );
  });
  testWidgets('51-Profile-deleteSheet', (tester) async {
    await _render(
      tester,
      '51-Profile-deleteSheet',
      Routes.settings,
      then: (t) => _tapText(t, 'Delete account'),
    );
  });
}
