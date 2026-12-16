# CueUp backend (Firebase)

Cloud Firestore, Authentication (phone, +92), Cloud Functions (TypeScript).

| Path | What it is |
| --- | --- |
| `firestore.rules` | Who can read and write what. The product rules live here. |
| `storage.rules` | Profile photos only, images up to 2 MB. |
| `firestore.indexes.json` | Query indexes. |
| `functions/` | `confirmMatch` and `disputeMatch` (the only code that moves a rating), `deleteAccount`, and the notification triggers. |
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

## Connect a real project

Only you can do these steps (they need your Google account):

1. Create a Firebase project and turn on **Authentication > Phone**, **Firestore** and **Functions** (the Blaze plan is needed for Functions).
2. `firebase login`, then in `firebase/`: `firebase use <project-id>`.
3. In `app/`: `flutterfire configure`. This creates `android/app/google-services.json` and `lib/firebase_options.dart`. Neither goes in git.
4. Add the `com.google.gms.google-services` Gradle plugin and call `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` (the FlutterFire CLI tells you how).
5. `firebase deploy --only firestore,functions,storage`.
6. Add clubs to `clubs/` and pros to `proPlayers/` in the console. Players cannot write them. Pros come from news reports, and the app says it is not an official PBSA ranking.
7. Run with `--dart-define=USE_FIREBASE=true` and no emulator host.

## Known limits (fix before launch)

- The feed filters to friends on the device. The rules let any signed-in player read any post, so a determined user could read posts they should not see. Tighten with an audience field and a rule, or fan-out writes.
- "They won't see you or be able to challenge you" after a block is only enforced in the app.
- Push notifications (Cloud Messaging) are not wired up yet. In-app notifications are.
- Profile photos are not wired up yet (the Storage rules are ready).
