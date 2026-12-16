import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/person.dart';
import '../../../data/providers.dart';
import '../providers/friends_providers.dart';

/// 32 Friend requests.
class FriendRequestsScreen extends ConsumerWidget {
  const FriendRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(incomingRequestsProvider);

    return AsyncScaffold<List<Person>>(
      title: 'Friend requests',
      value: requests,
      onRetry: () => ref.invalidate(incomingRequestsProvider),
      builder: (list) => ScreenScaffold(
        title: 'Friend requests',
        children: [
          if (list.isEmpty)
            const EmptyState(
              title: 'No requests',
              message: 'When someone adds you, the request shows up here.',
            )
          else
            for (final p in list) _RequestCard(person: p),
        ],
      ),
    );
  }
}

class _RequestCard extends ConsumerWidget {
  const _RequestCard({required this.person});

  final Person person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(friendsActionsProvider);

    return CueCard(
      child: Row(
        children: [
          Avatar.person(person, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: TitleBlock(
              person.name,
              lines: ['${person.city}, rating ${person.rating}'],
            ),
          ),
          const SizedBox(width: 8),
          CueButton(
            label: '',
            semanticLabel: 'Decline ${person.firstName}',
            icon: CueIcons.close,
            small: true,
            kind: CueButtonKind.outline,
            onPressed: () => actions.decline(person.id),
          ),
          const SizedBox(width: 8),
          CueButton(
            label: 'Accept',
            small: true,
            kind: CueButtonKind.green,
            onPressed: () {
              actions.accept(person.id);
              showCueToast('You and ${person.firstName} are friends');
            },
          ),
        ],
      ),
    );
  }
}
