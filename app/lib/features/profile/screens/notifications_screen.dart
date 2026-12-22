import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/app_notification.dart';
import '../../../data/providers.dart';
import '../providers/profile_providers.dart';

/// [text] with exactly one full stop at the end, for the screen reader label.
/// Notification texts usually end with one already.
String _sentence(String text) {
  final t = text.trim();
  if (t.isEmpty) return '';
  return RegExp(r'[.!?]$').hasMatch(t) ? t : '$t.';
}

/// 44 Notifications.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncScaffold<List<AppNotification>>(
      title: 'Notifications',
      value: ref.watch(notificationsProvider),
      onRetry: () => ref.invalidate(notificationsProvider),
      builder: (list) => ScreenScaffold(
        title: 'Notifications',
        actions: [
          CueButton(
            label: 'Mark all read',
            kind: CueButtonKind.outline,
            small: true,
            onPressed: () => ref.read(profileActionsProvider).markAllRead(),
          ),
          const SizedBox(width: 8),
        ],
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        gap: 0,
        children: [
          if (list.isEmpty)
            const EmptyState(
              title: 'Nothing new',
              message: 'Challenges, results and friend requests show up here.',
            )
          else
            for (final n in list) _NotificationRow(notification: n),
        ],
      ),
    );
  }
}

class _NotificationRow extends ConsumerWidget {
  const _NotificationRow({required this.notification});

  final AppNotification notification;

  IconData get _icon => switch (notification.kind) {
    NotificationKind.challenge => CueIcons.bolt,
    NotificationKind.result => CueIcons.check,
    NotificationKind.friendRequest => CueIcons.users,
    NotificationKind.shabash => CueIcons.star,
    NotificationKind.club => CueIcons.club,
  };

  void _open(BuildContext context) {
    final id = notification.targetId ?? '';
    switch (notification.target) {
      case NotificationTarget.challengeIncoming:
        context.push(Routes.challengeIncoming(id));
      case NotificationTarget.confirmResult:
        context.push(Routes.confirmResult(id));
      case NotificationTarget.friendRequests:
        context.push(Routes.friendRequests);
      case NotificationTarget.feed:
        context.go(Routes.feed);
      case NotificationTarget.clubDetail:
        context.push(Routes.clubDetail(id));
      case NotificationTarget.play:
        context.go(Routes.play);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = notification.unread;

    return Semantics(
      button: true,
      label:
          '${unread ? 'New. ' : ''}${notification.actor} '
          '${_sentence(notification.text)} ${notification.when}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () {
          ref.read(profileActionsProvider).markRead(notification.id);
          _open(context);
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: unread ? AppColors.greenSoft : AppColors.surface2,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _icon,
                  size: 20,
                  color: unread ? AppColors.green : AppColors.muted,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: notification.actor,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          // The text already starts with a space.
                          TextSpan(text: notification.text),
                        ],
                      ),
                      style: AppText.body,
                    ),
                    Text(notification.when, style: AppText.caption),
                  ],
                ),
              ),
              if (unread) ...[
                const SizedBox(width: 14),
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.green,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
