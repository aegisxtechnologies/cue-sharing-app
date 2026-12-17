import 'package:url_launcher/url_launcher.dart';

import '../widgets/cue_toast.dart';

/// Public pages, hosted on Firebase Hosting from `firebase/hosting/`.
abstract final class Links {
  static final Uri privacy = Uri.parse('https://cueup-b02a0.web.app/privacy');
  static final Uri terms = Uri.parse('https://cueup-b02a0.web.app/terms');
  static final Uri deleteAccount = Uri.parse(
    'https://cueup-b02a0.web.app/delete-account',
  );

  /// The support WhatsApp number, in international form without the plus.
  static const String supportWhatsApp = '923358017355';

  /// A WhatsApp chat with [phone], or a share sheet when [phone] is empty.
  /// `wa.me` opens the WhatsApp app when it is installed and the WhatsApp web
  /// page when it is not.
  static Uri whatsApp({String phone = '', String? text}) =>
      Uri.https('wa.me', '/$phone', text == null ? null : {'text': text});
}

/// Opens [uri] outside the app (browser or WhatsApp). Shows a toast when
/// nothing can open it.
Future<void> openLink(Uri uri) async {
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) showCueToast('Could not open the link');
  } on Object {
    showCueToast('Could not open the link');
  }
}
