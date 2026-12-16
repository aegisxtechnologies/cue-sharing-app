import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../router/routes.dart';
import '../theme/cue_icons.dart';
import 'screen_scaffold.dart';

/// The bell in the top corner of the tab screens. Shows a coral dot when
/// something is unread.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider).value ?? 0;
    return CueIconButton(
      icon: CueIcons.bell,
      semanticLabel: unread > 0
          ? 'Notifications, $unread new'
          : 'Notifications',
      showDot: unread > 0,
      onPressed: () => context.push(Routes.notifications),
    );
  }
}
