# CueUp (working name): project brief for the coding agent

CueUp is a social app for snooker players in Pakistan. Friends challenge each other, both players confirm the score, and a rating moves. There is a small feed, a list of clubs and a list of Pakistan's top players. This repo holds the Phase 1 design and, in `app/`, the Flutter app that implements it.

Read `PRODUCT.md` first. It says who the app is for and what it must never do.

## Source of truth for the UI

The design is finished. Do not redesign it. Build it.

- `screens/` has 53 PNGs, numbered in flow order (`01-Start-splash.png` ... `53-States-loading.png`). Look at the PNG before you build each screen.
- `prototype/CueUp-Phase1-screens.html` is a working prototype of the same 53 screens. Open it in a browser. It holds the exact copy, the sample data, the navigation between screens and the rating logic. When the PNG and your memory disagree, the PNG and the prototype win.
- `brand/` has the app icon, adaptive icon layers, notification icon and wordmark.
- `docs/PLAN.md` has the data model, roadmap and risks.

## Stack (decided)

- App: Flutter (stable channel) and Dart. One codebase for Android and iPhone. Material 3. The same look on both. Android is the first release.
- State: Riverpod. Routing: go_router.
- Backend: Firebase. Authentication (Google sign-in; the phone OTP code is kept but not used), Cloud Firestore, Cloud Storage, Cloud Messaging, Cloud Functions (TypeScript).
- No Rust, no custom server in Phase 1.
- IDE: Android Studio with the Flutter and Dart plugins.

## Folder layout

```
cue-sharing-app/
  CLAUDE.md  PRODUCT.md  README.md
  app/                      Flutter project. Open THIS folder in Android Studio.
    lib/
      main.dart  app.dart
      core/
        theme/              colors, text styles, ThemeData (tokens below)
        router/             go_router config, route names
        widgets/            shared components used by many screens
        utils/              formatters, validators
      data/
        models/             User, Club, Match, Challenge, Post, ProPlayer ...
        repositories/       abstract interfaces (one per area)
        mock/               in-memory implementations with the prototype's sample data
        firebase/           Firebase implementations (added in the last phase)
      features/
        start/  feed/  play/  friends/  clubs/  pros/  profile/  states/  admin/
          (each has screens/, widgets/, providers/)
    test/  integration_test/
    assets/fonts/           Inter (bundled, not downloaded at run time)
  firebase/
    firestore.rules  firestore.indexes.json  storage.rules  firebase.json
    functions/              TypeScript Cloud Functions
  screens/  prototype/  brand/  docs/
```

Work in `app/` for Dart and in `firebase/` for backend files. Do not edit `screens/`, `prototype/` or `brand/`.

## Design tokens

Take exact values from the `:root` CSS variables in the prototype HTML. Known values:

- Background `#0A0A0A`, surface `#141414`, surface 2 `#1E1E1E`, line `#2C2C2C`.
- Green `#2FCB5E` (soft `#123D22`, ink `#7BE29A`), amber `#F2A24E`, coral `#F0846C`, blue `#86B7F2`. Red ball `#B3261E`.
- Muted text `#A0A0A0`. Placeholder text `#8C8C8C`. Both pass 4.5:1 on the dark surfaces. Do not go darker.
- Font Inter. Type scale 12, 14, 16, 18, 22, 28. Radii 12, 14, 16, 24.
- Touch targets at least 48 dp, with at least 8 dp between targets.
- Primary buttons are white with dark text. Green marks the affirmative action and the selected state.
- Bottom navigation is Material 3 with a pill indicator: Feed, Play, Clubs, Pros, Profile.
- Respect reduced motion. Use tabular figures for scores and ratings.

## Rules of the product (never break these)

1. No betting and no money. "Betting or gambling" exists only as a report reason.
2. A result counts only after the other player confirms it. The rating changes only then. There is a dispute path.
3. Rating is Elo-style (K = 24). New players choose a starting rating of 200, 600, 900, 1200, 1600, 2000 or 2400 Elo after entering their profile details. After creation only the match confirmation Cloud Function changes it.
4. Google sign-in only (changed from phone OTP by the owner). No email or password form. Never show a player's email or phone number to another user.
5. Pakistan pros come from news reports. The UI says it is not an official PBSA ranking. Keep that text.
6. All names, clubs and ratings in the sample data are invented. Keep them as sample data only.

## Conventions

- Dart: `flutter analyze` must be clean. Use `const` where possible. Null safety. Feature code does not import from other features' internals; share through `core/` or `data/`.
- UI copy is English, sentence case. A button names its action ("Send challenge", not "Submit"). Copy the wording from the prototype.
- Screens talk to repositories through Riverpod providers, never to Firebase directly.
- One screen per file, named after the prototype id in snake_case (`enter_result_screen.dart`). Sheets in the prototype (decline, cancel, dispute, post menu, sign out, delete) are bottom sheets, not pages.
- No secrets in git. `app/android/app/google-services.json` and `firebase_options.dart` are created by the user with the FlutterFire CLI. If they are missing, say so and keep working on mock data.
- Commit small and often. Message style: `feat(play): enter result screen`.

## Commands

```
cd app
flutter pub get
flutter analyze
flutter test
flutter run                      # needs an emulator or a phone
dart format lib test
```
