# Build prompt for Claude Code

Paste everything under the line into Claude Code, started in the repo root (`cue-sharing-app/`). It reads `CLAUDE.md` by itself. Run it one phase at a time: after each phase, check the result, then say "continue to phase N".

---

You are building the CueUp Android and iPhone app with Flutter. Read `CLAUDE.md` and `PRODUCT.md` first and follow them. The design is finished: 53 screens in `screens/` (PNG) and `prototype/CueUp-Phase1-screens.html` (working prototype). Match them.

Work in phases. Stop at the end of each phase, summarise what you did in five lines or fewer, say what you could not verify, and wait for me.

## Phase 0: check the machine and ask me what you need

1. Run `flutter --version`, `flutter doctor -v` and `dart --version`. If Flutter is missing or `flutter doctor` shows problems, stop and tell me exactly what to install. Do not install system software without telling me. `docs/SETUP.md` has my setup steps.
2. Open the prototype in your head: list the 53 screen ids from the file names in `screens/`, grouped as in `CLAUDE.md`.
3. Ask me these before you create anything, in one message: the Android application id (for example `com.yourcompany.cueup`), whether the app name stays "CueUp", and which emulator or phone I will run on.

## Phase 1: scaffold

1. Create the Flutter project in `app/` with `flutter create --org <my org> --project-name cueup --platforms android,ios app`.
2. Add packages with `flutter pub add`: `flutter_riverpod`, `go_router`, `intl`, `shared_preferences`. Dev: `flutter_lints`, `mocktail`. Do not add Firebase yet.
3. Bundle the Inter font (weights 400, 500, 600, 700) in `app/assets/fonts/` and declare it in `pubspec.yaml`. If you cannot download it, tell me and use the system font for now.
4. Create the folders from `CLAUDE.md`.
5. Set the app name and the launcher icons from `brand/`: `icon-1024.png` for iPhone, and for Android the adaptive icon with `adaptive-foreground-432.png`, `adaptive-background-432.png` and `icon-monochrome-432.png`. Use `flutter_launcher_icons` if it fits. The notification icon is `brand/notification-96.png`.
6. Set the Android splash to the green background with the icon (Android 12 splash screen API).
7. Run `flutter analyze` and `flutter test`. Both must pass. Run the app once and confirm it opens.

## Phase 2: theme, shared widgets and a gallery

1. `core/theme`: colour tokens, a Material 3 dark `ThemeData`, the type scale, shape radii. Dark theme only for Phase 1.
2. Read the prototype HTML and list the repeated pieces. Build them as widgets in `core/widgets/`: primary and secondary and text buttons (48 dp), chips, text field with label, phone field with the +92 prefix, avatar, rating badge, pill, list row, card, section header, score stepper, post card, match row, toggle row, bottom sheet scaffold with scrim, empty state, skeleton block with a shimmer, snackbar, bottom navigation bar.
3. Build a developer-only route `/gallery` that lists all 53 screens as a grid. Each tile opens its screen. For now, each screen is a placeholder with its name.
4. Create `go_router` routes for all 53 screens, with the same navigation as the prototype (which button leads to which screen). Sheets open with `showModalBottomSheet`.

Done when: the gallery opens, every tile navigates, and the bottom navigation switches tabs.

## Phase 3: models, repositories and mock data

1. Models in `data/models/`: User, Club, ClubMember, Friendship, Challenge, Match, Post, Comment, ProPlayer, AppNotification. Fields follow `docs/PLAN.md` section 6 and what the prototype shows.
2. Match status values: `challenged`, `accepted`, `declined`, `cancelled`, `awaitingConfirmation`, `confirmed`, `disputed`.
3. Abstract repositories in `data/repositories/`: AuthRepository, UserRepository, FriendRepository, ClubRepository, MatchRepository, FeedRepository, ProRepository, NotificationRepository.
4. Mock implementations in `data/mock/` that hold the prototype's sample data in memory and behave like the real thing, including delays of about 300 ms.
5. `Elo` in `core/utils/elo.dart`: expected score, K = 24, rounding as in the prototype. Write unit tests with at least five cases, including the case from the prototype (a win that gives +14 and a new rating of 1214).
6. Riverpod providers expose the repositories. Screens never import the mock classes directly.

## Phase 4: build the screens, feature by feature

Order: start, play, friends, feed, clubs, pros, profile, states. For each screen:

1. Open its PNG in `screens/` and find the same screen in the prototype HTML.
2. Build it with the shared widgets. Copy the wording exactly. Handle the states the prototype handles: empty, error, and a disabled button until the form is valid.
3. Wire it to the repositories through providers.
4. Run the app and compare with the PNG at the same size. Fix any difference in spacing, size or colour.
5. `flutter analyze` clean. Commit: `feat(<feature>): <screen>`.

Rules:
- The full flow must work on mock data: splash, sign-in with a phone number, OTP (use any 6 digits; one wrong code shows the error screen), profile, club, friends, challenge, accept, enter result, opponent confirms, rating changes, post to the feed.
- The result flow is the core of the app. Follow the prototype: the entering player submits, the match goes to `awaitingConfirmation`, the other player confirms or disputes. Only `confirmed` changes ratings.
- Splash goes to welcome after about 1.8 seconds. Respect reduced motion.
- Accessibility: every tap target at least 48 dp, labels on icon buttons, text contrast as in `CLAUDE.md`, a sensible focus order, and the screen works at 130% font scale without cut-off text.
- Test at 360 x 800 and at 412 x 915. Nothing may overflow.

Stop after each feature (not each screen) and show me a short list: screens done, anything that differs from the design and why.

## Phase 5: tests

1. Widget tests for: phone field validation, score stepper, challenge form, the result confirmation states.
2. One `integration_test` that runs the main flow from splash to a rating change on mock data.
3. `flutter analyze`, `flutter test` and the integration test must all pass.

## Phase 6: Firebase (only after I say my Firebase project is ready)

I will do the console steps in `docs/SETUP.md` myself: create the project, switch on phone sign-in, upgrade to the Blaze plan, run `firebase login` and `flutterfire configure`. If `firebase_options.dart` is missing, stop and tell me.

1. `flutter pub add firebase_core firebase_auth cloud_firestore firebase_storage firebase_messaging`. Initialise Firebase in `main.dart`.
2. Write Firebase implementations of the repositories in `data/firebase/`. One provider switch chooses mock or Firebase, so I can still run on mock data.
3. Firestore design: `users/{uid}`, `users/{uid}/friends/{friendUid}`, `clubs/{id}`, `clubs/{id}/members/{uid}`, `matches/{id}` (players, status, scores, highest breaks, club, confirmations), `posts/{id}`, `posts/{id}/likes/{uid}`, `posts/{id}/comments/{id}`, `notifications/{uid}/items/{id}`, `blocks/{uid}/blocked/{uid}`, `reports/{id}`, `pros/{id}` (read only, seeded by an admin).
4. `firebase/firestore.rules`: a user reads and writes only their own profile fields (never `rating`). Only the two players of a match can read it. Only the opponent can move a match to `confirmed`. Nobody can write `rating` from the app. Blocked users cannot see each other's posts. Add rules tests that use the Firebase emulator.
5. `firebase/functions/` in TypeScript: `onMatchConfirmed` applies the Elo update to both players in one transaction and writes the match's rating change; `onChallengeCreated` and `onResultEntered` send push notifications with Cloud Messaging. Add unit tests for the Elo function that match the Dart tests.
6. Run everything against the Firebase Emulator Suite first (`firebase emulators:start`). Show me the test results before anything touches the real project.
7. Never deploy (`firebase deploy`) without asking me.

## Always

- If something in the design is unclear or missing, ask me instead of guessing.
- If a task needs a decision I have not made (a package name, a colour, a copy change), ask.
- Do not change the screens or the product rules. Tell me if you think one is wrong.
- Keep a file `docs/BUILD_LOG.md` with one line per finished screen and the open questions.
