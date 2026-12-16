import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/feed_skeleton.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/widgets/screen_scaffold.dart';

/// 53 Loading. The feed while it loads. Tap to see the loaded feed.
class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.go(Routes.feed),
      child: const ScreenScaffold(
        header: CueTabHeader(
          title: 'Feed',
          subtitle: 'Friends and clubs',
          actions: [NotificationBell()],
        ),
        children: [FeedSkeleton()],
      ),
    );
  }
}
