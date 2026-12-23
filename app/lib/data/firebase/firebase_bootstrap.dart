import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show debugPrint, kReleaseMode;

/// Run with `--dart-define=USE_FIREBASE=true` to use Firebase instead of the
/// in-memory sample data.
const bool kUseFirebase = bool.fromEnvironment('USE_FIREBASE');

/// Run with `--dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2` to talk to the
/// local Firebase emulators (10.0.2.2 is the host machine from an Android
/// emulator). Leave it out to use a real project.
const String kEmulatorHost = String.fromEnvironment('FIREBASE_EMULATOR_HOST');

/// Run with `--dart-define=FIREBASE_TEST_PHONE=true` on an emulator to skip
/// Google's app verification (Play Integrity, then a reCAPTCHA page that often
/// fails on emulators). It only works for the fictional test numbers listed in
/// the Firebase console under Authentication > Phone, so it cannot be used to
/// sign in with a real number. Leave it off on real phones.
const bool kTestPhoneOnly = bool.fromEnvironment('FIREBASE_TEST_PHONE');

/// Turns on App Check so Firebase can tell the real app from a script.
///
/// Release builds prove themselves with Play Integrity. Debug builds use the
/// debug provider: on first run it logs a token (search the log for
/// "DebugAppCheckProvider") that you add under App Check > Apps > Manage debug
/// tokens in the Firebase console. Until App Check is enforced in the console
/// this only adds a token to requests, so a failure here must never stop the
/// app from starting. Skipped on the emulators, which do not check tokens.
Future<void> _activateAppCheck() async {
  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kReleaseMode
          ? const AndroidPlayIntegrityProvider()
          : const AndroidDebugProvider(),
    );
  } on Object catch (e) {
    debugPrint('App Check could not start: $e');
  }
}

/// Starts Firebase. A no-op when the app runs on sample data.
///
/// Emulator mode needs no project and no secrets: it uses a made-up `demo-`
/// project, which the emulators accept. Real mode reads the config the
/// FlutterFire CLI creates (`google-services.json`), which is not in git.
Future<void> initFirebase() async {
  if (!kUseFirebase) return;

  if (kEmulatorHost.isEmpty) {
    await Firebase.initializeApp();
    await _activateAppCheck();
    if (kTestPhoneOnly) {
      await FirebaseAuth.instance.setSettings(
        appVerificationDisabledForTesting: true,
      );
    }
    return;
  }

  // The Android build skips the Google services plugin for emulator runs (see
  // android/app/build.gradle.kts), so there is no default app to clash with.
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      // Synthetic emulator value. Android requires A followed by 38 characters.
      // This placeholder has no Google API key prefix or associated credentials.
      apiKey: 'A00000000000000000000000000000000000000',
      appId: '1:1:android:cueupdemo',
      messagingSenderId: '1',
      projectId: 'demo-cueup',
      storageBucket: 'demo-cueup.appspot.com',
    ),
  );
  await FirebaseAuth.instance.useAuthEmulator(kEmulatorHost, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(kEmulatorHost, 8080);
  FirebaseFunctions.instance.useFunctionsEmulator(kEmulatorHost, 5001);
  await FirebaseStorage.instance.useStorageEmulator(kEmulatorHost, 9199);
}
