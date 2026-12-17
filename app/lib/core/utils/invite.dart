import 'package:url_launcher/url_launcher.dart';

import '../widgets/cue_toast.dart';

/// Opens WhatsApp with a ready-to-send invite. `wa.me` opens the WhatsApp app
/// when it is installed and the WhatsApp web page when it is not.
///
/// The message has no store link yet: add it here once the app is on Google
/// Play, so friends land on the install page.
Future<void> inviteOnWhatsApp() async {
  const message =
      'Join me on CueUp. Challenge your friends at snooker, keep the score '
      'and climb the rating.';
  final uri = Uri.https('wa.me', '/', {'text': message});
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) showCueToast('Could not open WhatsApp');
  } on Object {
    showCueToast('Could not open WhatsApp');
  }
}
