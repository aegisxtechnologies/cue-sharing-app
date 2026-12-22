import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/utils/state_holder.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_text_field.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/person.dart';
import '../../../data/providers.dart';

final _friendSearchProvider = holder<String>('');

/// 16 Pick who to challenge.
class NewChallenge1Screen extends ConsumerWidget {
  const NewChallenge1Screen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friends = ref.watch(friendsProvider);
    final query = ref.watch(_friendSearchProvider).trim().toLowerCase();

    return AsyncScaffold<List<Person>>(
      title: 'Who do you want to play?',
      value: friends,
      onRetry: () => ref.invalidate(friendsProvider),
      builder: (all) {
        final list =
            all
                .where(
                  (f) =>
                      query.isEmpty ||
                      f.name.toLowerCase().contains(query) ||
                      f.handle.contains(query),
                )
                .toList()
              ..sort((a, b) => b.rating.compareTo(a.rating));

        return ScreenScaffold(
          title: 'Who do you want to play?',
          children: [
            CueTextField(
              icon: CueIcons.search,
              hintText: 'Search friends',
              semanticLabel: 'Search friends',
              onChanged: (v) => ref.read(_friendSearchProvider.notifier).set(v),
            ),
            for (final f in list) _FriendChoice(friend: f),
            if (list.isEmpty)
              Text(
                all.isEmpty
                    ? 'Add a friend first, then challenge them here.'
                    : 'No friends match that.',
                style: const TextStyle(
                  fontSize: AppFontSizes.caption,
                  color: AppColors.muted,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FriendChoice extends ConsumerWidget {
  const _FriendChoice({required this.friend});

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
      onTap: () {
        ref.read(challengeDraftProvider.notifier).startWith(friend.id);
        context.push(Routes.newChallenge2);
      },
    );
  }
}
