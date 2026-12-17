import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/utils/links.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';

/// 49 Help and rules.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      title: 'Help and rules',
      children: [
        const CueCard(
          padding: EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Play fair', style: AppText.largeStrong),
              SizedBox(height: 6),
              Text(
                'Enter the real score. Both players confirm it. CueUp is for '
                'bragging rights only, so no betting or money on matches.',
                style: AppText.body,
              ),
            ],
          ),
        ),
        Column(
          children: [
            CueListRow(
              leadingIcon: CueIcons.whatsapp,
              title: 'Contact us on WhatsApp',
              subtitle: 'We reply within a day',
              onTap: () =>
                  openLink(Links.whatsApp(phone: Links.supportWhatsApp)),
            ),
            CueListRow(
              leadingIcon: CueIcons.lock,
              title: 'Privacy policy',
              onTap: () => openLink(Links.privacy),
            ),
            CueListRow(
              leadingIcon: CueIcons.info,
              title: 'Terms of use',
              onTap: () => openLink(Links.terms),
            ),
          ],
        ),
      ],
    );
  }
}
