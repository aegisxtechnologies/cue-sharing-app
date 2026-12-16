import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/person.dart';
import '../../../data/providers.dart';

/// 30 Friends.
class FriendsScreen extends ConsumerWidget {
  const FriendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friends = ref.watch(friendsProvider);
    final requests = ref.watch(incomingRequestsProvider);

    return AsyncScaffold<(List<Person>, List<Person>)>(
      title: 'Friends',
      value: zip2(friends, requests),
      onRetry: () => ref.invalidate(friendsProvider),
      builder: (data) {
        final (list, incoming) = data;
        return ScreenScaffold(
          title: 'Friends',
          actions: [
            CueIconButton(
              icon: CueIcons.plus,
              semanticLabel: 'Add friend',
              onPressed: () => context.push(Routes.addFriend),
            ),
          ],
          children: [
            if (incoming.isNotEmpty)
              CueCard(
                tone: CardTone.amber,
                onTap: () => context.push(Routes.friendRequests),
                child: Row(
                  children: [
                    const Icon(
                      CueIcons.users,
                      size: 22,
                      color: AppColors.amber,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TitleBlock(
                        plural(incoming.length, 'friend request'),
                        titleStyle: AppText.bodyStrong,
                        lines: [
                          incoming.length == 1
                              ? '${incoming.first.name} wants to connect.'
                              : '${incoming.first.name} and '
                                    '${incoming.length - 1} more want to '
                                    'connect.',
                        ],
                        lineColor: AppColors.amberInk,
                      ),
                    ),
                    const Icon(
                      CueIcons.chevron,
                      size: 18,
                      color: AppColors.amber,
                    ),
                  ],
                ),
              ),
            CueCard(
              onTap: () => context.push(Routes.leaderboard),
              child: const Row(
                children: [
                  Icon(CueIcons.trophy, size: 22, color: AppColors.yellow),
                  SizedBox(width: 12),
                  Expanded(
                    child: TitleBlock(
                      'Friends leaderboard',
                      lines: ['See where you rank among friends.'],
                    ),
                  ),
                  Icon(CueIcons.chevron, size: 18, color: AppColors.muted),
                ],
              ),
            ),
            for (final f in list) _FriendRow(friend: f),
          ],
        );
      },
    );
  }
}

class _FriendRow extends ConsumerWidget {
  const _FriendRow({required this.friend});

  final Person friend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h2h = ref.watch(headToHeadProvider(friend.id)).value;
    final record = h2h != null && h2h.hasPlayed
        ? ', you ${h2h.won}–${h2h.lost}'
        : '';

    return CueListRow(
      leading: Avatar.person(friend, size: 44),
      boldTitle: true,
      title: friend.name,
      subtitle: '${friend.city}, rating ${friend.rating}$record',
      onTap: () => context.push(Routes.friendProfile(friend.id)),
    );
  }
}
