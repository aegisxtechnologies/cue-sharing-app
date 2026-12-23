import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/providers.dart';
import '../sheets/delete_sheet.dart';
import '../sheets/sign_out_sheet.dart';

/// 45 Settings.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isModerator = ref.watch(isModeratorProvider).value ?? false;
    return ScreenScaffold(
      title: 'Settings',
      children: [
        Column(
          children: [
            CueListRow(
              leadingIcon: CueIcons.bell,
              title: 'Notifications',
              subtitle: 'Challenges, results, friends',
              onTap: () => context.push(Routes.notifSettings),
            ),
            CueListRow(
              leadingIcon: CueIcons.shield,
              title: 'Privacy',
              subtitle: 'Who can challenge you, blocked people',
              onTap: () => context.push(Routes.privacy),
            ),
            CueListRow(
              leadingIcon: CueIcons.info,
              title: 'Help and rules',
              subtitle: 'Fair play, terms, contact us',
              onTap: () => context.push(Routes.help),
            ),
            // Only for moderators (admins/{uid} in the Firebase console).
            if (isModerator)
              CueListRow(
                leadingIcon: CueIcons.shield,
                title: 'Moderation',
                subtitle: 'Reports, disputes, club suggestions',
                onTap: () => context.push(Routes.moderation),
              ),
            CueListRow(
              leadingIcon: CueIcons.signOut,
              title: 'Sign out',
              showChevron: false,
              onTap: () => showSignOutSheet(context),
            ),
            CueListRow(
              leadingIcon: CueIcons.trash,
              title: 'Delete account',
              showChevron: false,
              subtitle: 'Removes your profile and matches',
              onTap: () => showDeleteSheet(context),
            ),
          ],
        ),
        const Text(
          'CueUp 0.1 prototype',
          textAlign: TextAlign.center,
          style: AppText.bodyMuted,
        ),
      ],
    );
  }
}
