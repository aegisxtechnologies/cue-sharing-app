import 'package:cueup/app.dart';
import 'package:cueup/core/router/app_router.dart';
import 'package:cueup/core/router/routes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _open(WidgetTester tester, String location) async {
  tester.view.physicalSize = const Size(412 * 2.625, 892 * 2.625);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        routerProvider.overrideWithValue(
          buildRouter(initialLocation: location),
        ),
      ],
      child: const CueUpApp(),
    ),
  );
  // The mock repositories answer on the next microtask. Skeletons animate
  // forever, so pump a few frames instead of waiting for them to settle.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('the feed opens with the five tabs', (tester) async {
    await _open(tester, Routes.feed);

    expect(find.byType(NavigationBar), findsOneWidget);
    for (final label in ['Feed', 'Play', 'Clubs', 'Pros', 'Profile']) {
      expect(find.text(label), findsWidgets);
    }
  });

  testWidgets('the profile tab shows the rating and a settings button', (
    tester,
  ) async {
    await _open(tester, Routes.me);

    expect(find.textContaining('Rating'), findsWidgets);
    expect(find.bySemanticsLabel('Settings'), findsOneWidget);
  });

  testWidgets('settings leads to the sign out sheet', (tester) async {
    await _open(tester, Routes.settings);

    await tester.tap(find.text('Sign out'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Sign out of CueUp?'), findsOneWidget);
    expect(find.text('Stay signed in'), findsOneWidget);
  });

  testWidgets('the pros list says it is not an official ranking', (
    tester,
  ) async {
    await _open(tester, Routes.pros);

    expect(find.textContaining('official'), findsWidgets);
  });

  testWidgets('no connection screen has a try again button', (tester) async {
    await _open(tester, Routes.noConnection);

    expect(find.text('No connection'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
