import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/cue_switch.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/app_notification.dart';
import '../../../data/providers.dart';
import '../providers/profile_providers.dart';

/// 46 Notification settings.
class NotifSettingsScreen extends ConsumerWidget {
  const NotifSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncScaffold<NotificationPrefs>(
      title: 'Notifications',
      value: ref.watch(notificationPrefsProvider),
      onRetry: () => ref.invalidate(notificationPrefsProvider),
      builder: (prefs) {
        void set(NotificationPrefs next) =>
            ref.read(profileActionsProvider).setPrefs(next);

        return ScreenScaffold(
          title: 'Notifications',
          gap: 0,
          children: [
            _ToggleRow(
              title: 'Challenges',
              subtitle: 'Someone sends you a challenge',
              value: prefs.challenges,
              onChanged: (v) => set(prefs.copyWith(challenges: v)),
            ),
            _ToggleRow(
              title: 'Results',
              subtitle: 'A result needs your confirmation',
              value: prefs.results,
              onChanged: (v) => set(prefs.copyWith(results: v)),
            ),
            _ToggleRow(
              title: 'Friend requests',
              subtitle: 'Someone adds you',
              value: prefs.friends,
              onChanged: (v) => set(prefs.copyWith(friends: v)),
            ),
            _ToggleRow(
              title: 'Shabash and comments',
              subtitle: 'Reactions to your posts',
              value: prefs.shabash,
              onChanged: (v) => set(prefs.copyWith(shabash: v)),
            ),
          ],
        );
      },
    );
  }
}

/// A whole row is the switch, so the touch target is the full width.
class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      toggled: value,
      label: '$title. $subtitle',
      excludeSemantics: true,
      onTap: () => onChanged(!value),
      child: CueListRow(
        title: title,
        subtitle: subtitle,
        showChevron: false,
        trailing: ExcludeSemantics(child: CueSwitch(value: value)),
        onTap: () => onChanged(!value),
      ),
    );
  }
}
