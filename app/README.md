# CueUp app (Flutter)

Challenge your friends and keep the snooker score. One codebase for Android and iPhone. Android is the first release.

## Run it

Flutter stable and Android Studio with the Flutter and Dart plugins. Open this folder (`app/`) in Android Studio.

```
flutter pub get
flutter run                       # sample data from data/mock, no Firebase
```

Build switches (`--dart-define`):

| Switch | What it does |
| --- | --- |
| `USE_FIREBASE=true` | Use Firebase instead of the sample data. |
| `FIREBASE_EMULATOR_HOST=10.0.2.2` | Talk to the local Firebase emulators (10.0.2.2 is your computer, seen from an Android emulator). Also shows the test player buttons on the welcome screen. |
| `CRASHLYTICS_TEST=true` | A release build sends one test crash report on launch. |

Examples:

```
# against the local emulators (start them first, see firebase/README.md)
flutter run --dart-define=USE_FIREBASE=true --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2

# against the real project (needs google-services.json and firebase_options.dart)
flutter run --dart-define=USE_FIREBASE=true
flutter build appbundle --release --dart-define=USE_FIREBASE=true
```

## Check it

```
dart format lib test integration_test
flutter analyze                   # must be clean
flutter test                      # unit and widget tests (sample data)
flutter test integration_test/firebase_repositories_test.dart -d emulator-5554 \
  --dart-define=USE_FIREBASE=true --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2
```

The integration test runs every Firebase repository against the local emulators: sign-in, profiles and usernames, friends, a full challenge and confirmation with the rating, live notifications, disputes, the feed, clubs, spam limits, blocking, moderation, photo upload and account deletion.

## How the code is laid out

```
lib/
  main.dart  app.dart           start-up, error handling, live updates (LiveRefresh)
  core/                         theme tokens, router, shared widgets, formatters
  data/
    models/                     User, Club, Match, Challenge, Post, ProPlayer ...
    repositories/               one interface per area
    mock/                       sample data from the prototype
    firebase/                   the Firebase implementations
    providers.dart              Riverpod providers; picks mock or Firebase
  features/
    start feed play friends clubs pros profile states admin
      screens/ widgets/ providers/
```

Screens read data through Riverpod providers and never call Firebase directly. One screen per file, named after its prototype id.

## Reading less from the database

Firestore bills per document read. The app keeps reads low: the feed shows the 20 newest posts with counts (comments load when a post opens), live updates come from a listener on the newest notification, clubs show member counts, and match history shows the latest 50 results with totals kept on the profile. Details in `firebase/README.md`, "Reads and cost".

## Files that are not in git

Created on your computer, never committed:

- `android/app/google-services.json` and `lib/firebase_options.dart` (from `flutterfire configure`)
- `firebase.json` in this folder (written by the FlutterFire CLI)
- `android/key.properties` and `android/upload-keystore.jks` (the Play upload key; back both up)

Without the first two the app still runs on the sample data and the emulators.
