import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/feed_skeleton.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/person.dart';
import '../../../data/models/post.dart';
import '../../../data/providers.dart';
import '../widgets/feed_empty_body.dart';
import '../widgets/post_card.dart';

/// 08 Feed. Friends and clubs.
class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = ref.watch(postsProvider);
    final me = ref.watch(meProvider);

    return AsyncScaffold<(List<Post>, Person)>(
      value: zip2(posts, me),
      header: const CueTabHeader(
        title: 'Feed',
        subtitle: 'Friends and clubs',
        actions: [NotificationBell()],
      ),
      skeleton: const FeedSkeleton(),
      onRetry: () => ref.invalidate(postsProvider),
      builder: (data) {
        final (list, me) = data;
        return ScreenScaffold(
          // New posts by friends show when the player pulls down, comes back
          // to the app or posts something. The feed is not read again on
          // every screen change: it costs a few reads per post.
          onRefresh: () => ref.refresh(postsProvider.future),
          header: const CueTabHeader(
            title: 'Feed',
            subtitle: 'Friends and clubs',
            actions: [NotificationBell()],
          ),
          children: [
            if (list.isEmpty)
              const FeedEmptyBody()
            else ...[
              ComposeTeaser(me: me),
              for (final post in list) PostCard(post: post),
            ],
          ],
        );
      },
    );
  }
}

/// The card at the top of the feed that opens the "New post" screen.
class ComposeTeaser extends StatelessWidget {
  const ComposeTeaser({required this.me, super.key});

  final Person me;

  @override
  Widget build(BuildContext context) {
    return CueCard(
      onTap: () => context.push(Routes.compose),
      semanticLabel: 'New post. Share a result, a break or a challenge.',
      child: ExcludeSemantics(
        child: Row(
          children: [
            Avatar.person(me),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Share a result, a break or a challenge…',
                style: AppText.bodyMuted,
              ),
            ),
            const Icon(CueIcons.edit, size: 20, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
