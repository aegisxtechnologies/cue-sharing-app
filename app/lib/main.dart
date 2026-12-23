import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/widgets/cue_toast.dart';
import 'data/firebase/firebase_bootstrap.dart';
import 'data/firebase/firebase_crash_reporting.dart';
import 'data/repositories/app_exception.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // An [AppException] already has wording for the player ("Slow down...").
  // Show it and carry on. Anything else is a real crash: release builds on
  // the real project send it to Crashlytics, others use the default handler.
  PlatformDispatcher.instance.onError = (error, stack) {
    if (error is AppException) {
      showCueToast(error.message);
      return true;
    }
    return reportCrash(error, stack);
  };
  // Sample data by default. `--dart-define=USE_FIREBASE=true` switches every
  // repository to Firebase (see firebase_bootstrap.dart).
  await initFirebase();
  await startCrashReporting();
  runApp(const ProviderScope(child: CueUpApp()));
}
