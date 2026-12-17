import 'links.dart';

/// Opens WhatsApp with a ready-to-send invite for the player to share.
///
/// The message has no store link yet: add it here once the app is on Google
/// Play, so friends land on the install page.
Future<void> inviteOnWhatsApp() => openLink(
  Links.whatsApp(
    text:
        'Join me on CueUp. Challenge your friends at snooker, keep the score '
        'and climb the rating.',
  ),
);
