import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import 'firebase_bootstrap.dart' show kEmulatorHost, kUseFirebase;

/// Run a release build with `--dart-define=CRASHLYTICS_TEST=true` to send one
/// test report and check the setup (look for it under Crashlytics in the
/// Firebase console, or for "Crashlytics" in the logcat).
const bool kCrashlyticsTest = bool.fromEnvironment('CRASHLYTICS_TEST');

/// True once crash reports go to Crashlytics: release builds on the real
/// project only. Debug builds, the sample data and the local emulators (a
/// made-up project) never send anything.
bool get crashReportingOn =>
    kUseFirebase && kEmulatorHost.isEmpty && kReleaseMode;

/// Sends errors the app does not handle to Crashlytics. Call after
/// initFirebase(). No names, emails or player ids are attached: a report has
/// the error, where it happened and the phone model.
Future<void> startCrashReporting() async {
  if (!kUseFirebase || kEmulatorHost.isNotEmpty) return;
  final crashlytics = FirebaseCrashlytics.instance;
  await crashlytics.setCrashlyticsCollectionEnabled(crashReportingOn);
  if (!crashReportingOn) return;

  FlutterError.onError = crashlytics.recordFlutterFatalError;
  if (kCrashlyticsTest) {
    await crashlytics.recordError(
      Exception('CueUp crash reporting test'),
      StackTrace.current,
      reason: 'test report from a CRASHLYTICS_TEST build',
    );
    await crashlytics.sendUnsentReports();
    debugPrint('Crashlytics test report sent');
  }
}

/// Reports an error nothing else handled. Returns false when reporting is off.
bool reportCrash(Object error, StackTrace stack) {
  if (!crashReportingOn) return false;
  FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
  return true;
}
