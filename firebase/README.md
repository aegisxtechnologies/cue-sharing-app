# CueUp backend (Firebase)

Cloud Firestore, Authentication (Google sign-in), Cloud Storage (profile photos), Cloud Messaging (push), Cloud Functions (TypeScript), Hosting (the privacy policy, terms and account deletion pages in `hosting/`).

Live project: `cueup-b02a0` on the Spark plan. Deployed: Firestore rules and indexes, Hosting. Waiting for the Blaze plan: Cloud Functions and Storage (see `docs/LAUNCH.md`). Until then, results cannot be confirmed on the live project; everything works on the local emulators.

| Path | What it is |
| --- | --- |
| `firestore.rules` | Who can read and write what. The product rules live here. |
| `storage.rules` | Profile photos only, images up to 2 MB. |
| `firestore.indexes.json` | Query indexes. |
| `functions/` | `confirmMatch` (the only code that moves a rating; also keeps wins, losses and best break on the profile), `disputeMatch`, `deleteAccount`, and the notification triggers that also send push. |
| `hosting/` | Privacy policy, terms and the account deletion page. |
| `tests/` | Tests that run against the local emulators. |

## Try it with no Firebase project (emulators)

You need Node and Java. Android Studio ships a Java you can use:
`$env:JAVA_HOME = 'C:\Program Files\Android\Android Studio1\jbr'`.

```
cd firebase/functions && npm install && npm run build
cd ../tests && npm install

npm run emulators     # runs the rules and function tests, then stops
npm start             # leaves the emulators running (UI on http://127.0.0.1:4000)
```

With `npm start` running and an Android emulator open, from `app/`:

```
# the app on Firebase (phone codes show in the emulator UI, Authentication tab)
flutter run --dart-define=USE_FIREBASE=true --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2

# the repository tests
flutter test integration_test/firebase_repositories_test.dart -d emulator-5554 \
  --dart-define=USE_FIREBASE=true --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2
```

Without `USE_FIREBASE=true` the app runs on the sample data, as before.

## Test by hand on two phones (local database)

This is the full app against a database on your own computer, with the real
security rules and the real rating function. Nothing touches your Firebase
project, so you can break things freely.

```
cd firebase/tests
npm run dev      # starts Auth, Firestore and Functions. Saves data on Ctrl+C.
npm run seed     # (second terminal) adds sample clubs and pros. Once is enough.
```

Then build the app once and put it on two Android emulators:

```
cd app
flutter build apk --debug --dart-define=USE_FIREBASE=true --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2
adb -s emulator-5554 install -r build/app/outputs/flutter-apk/app-debug.apk
adb -s emulator-5556 install -r build/app/outputs/flutter-apk/app-debug.apk
```

Start the two phones with `emulator -avd Pixel_6 -port 5554` and
`emulator -avd Cue_Sync_B -port 5556`. Two emulators need about 6 GB of RAM on
top of the build, so boot the second one after the build has finished.

In an emulator build the welcome screen has four **test player** buttons (ali,
bob, cara, dan) instead of a working Google sign-in. Sign in as ali on one
phone and bob on the other, and play a whole match between them. The test
buttons are not in normal builds, and the sign-in code refuses to run unless
the app was started against the emulators.

The database lives in `firebase/tests/emulator-data/` (not in git). Delete that
folder for a clean start. Look at the data in the Emulator UI,
http://127.0.0.1:4000.

## Connect a real project

Only you can do these steps (they need your Google account):

Done for `cueup-b02a0`. For a new project, only you can do these steps (they need your Google account):

1. Create a Firebase project and turn on **Authentication > Google**, **Firestore**, **Storage** and **Functions** (Storage and Functions need the Blaze plan).
2. `firebase login`, then in `firebase/`: `firebase use <project-id>`.
3. In `app/`: `flutterfire configure`. This creates `android/app/google-services.json` and `lib/firebase_options.dart`. Neither goes in git.
4. Add the SHA-1 and SHA-256 of the debug and upload keys to the Android app in Firebase (Google sign-in needs them).
5. `firebase deploy --only firestore,functions,storage,hosting`.
6. Add clubs to `clubs/` and pros to `proPlayers/` (console, or a moderator in the app adds clubs). Players cannot write them. Pros come from news reports, and the app says it is not an official PBSA ranking.
7. Run with `--dart-define=USE_FIREBASE=true` and no emulator host.

## Known limits (fix before launch)

- Club posts are saved once per club and visible to its members. Anyone can join a club (up to 10 joins a day), so a club post is visible to anyone who joins that club.
- Spam limits: every challenge, friend request, post, comment, report, club join and club suggestion has a cooldown and a daily maximum (see `dailyMax` in `firestore.rules`).
- Rating farming: only the first 3 confirmed results between the same two players in 24 hours move their ratings (`confirmMatch`). Someone with many fake accounts can still farm; that needs identity checks.

## Reads and cost

Firestore bills per document read, so the app reads as little as it can:

- The feed shows the 20 newest posts. Each post costs about 3 reads (Shabash count, your Shabash, comment count). Comments are read only when a post is opened. The feed reads again when you pull it down or come back to the app after 30 seconds or more, not on every screen change.
- Live updates come from one listener on your newest notification (one read per new notification). Open challenges are checked every 60 seconds, because an accepted challenge has no notification.
- Clubs show member counts (one read per club), not member lists. A club screen checks only which of your friends are members.
- Match history shows your latest 50 results. Played, won and best break live on your profile (kept by `confirmMatch`). Notifications show the latest 50.

## Moderators

A moderator reviews reports, disputed results and club suggestions in the app
(Settings > Moderation), removes reported posts and adds clubs. To make someone
a moderator, add a document in the Firebase console at `admins/<their uid>`
(any field, for example `note: "owner"`). Find the uid under Authentication >
Users. Nobody can make themselves a moderator from the app, and moderators
still cannot change ratings or results.

## Crash reports

Release builds on the real project send crashes to Crashlytics (Firebase
console > Crashlytics). Debug builds, the sample data and the emulators send
nothing. To check the setup, build a release with
`--dart-define=CRASHLYTICS_TEST=true`: it sends one test report on launch.

## Release signing

`app/android/key.properties` and `app/android/upload-keystore.jks` hold the Play upload key. Neither is in git. Back both up somewhere safe (a password manager or an encrypted drive). Without them you cannot publish updates until Google resets your upload key. Their SHA-1 and SHA-256 are registered in Firebase. When Play App Signing is on, also add the Play signing key's fingerprints (Play Console, App integrity).

## Push notifications and photos

Both are built and tested on the emulators. Push needs the functions deployed (Blaze); Cloud Messaging has no emulator, so the functions skip sending there. Photos need Storage set up on the live project (Blaze), then `firebase deploy --only storage`.
