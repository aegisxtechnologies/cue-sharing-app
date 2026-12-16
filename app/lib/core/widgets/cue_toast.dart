import 'package:material_ui/material_ui.dart';

/// Attached to the app so a toast can show after the screen that asked for it
/// has already gone.
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// A short white message near the bottom, like "Profile saved".
void showCueToast(String message) {
  final messenger = scaffoldMessengerKey.currentState;
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, textAlign: TextAlign.center),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        duration: const Duration(milliseconds: 2200),
      ),
    );
}
