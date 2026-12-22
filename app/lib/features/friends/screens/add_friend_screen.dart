import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/utils/invite.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_pill.dart';
import '../../../core/widgets/cue_text_field.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/no_connection_view.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/person.dart';
import '../../../data/providers.dart';
import '../providers/friends_providers.dart';

/// 31 Add a friend.
class AddFriendScreen extends ConsumerWidget {
  const AddFriendScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(addFriendQueryProvider);
    final results = ref.watch(peopleSearchProvider(query));

    return ScreenScaffold(
      title: 'Add a friend',
      children: [
        CueTextField(
          icon: CueIcons.search,
          hintText: 'Name or username',
          semanticLabel: 'Search',
          onChanged: (v) => ref.read(addFriendQueryProvider.notifier).set(v),
        ),
        CueCard(
          onTap: inviteOnWhatsApp,
          child: const Row(
            children: [
              Icon(CueIcons.whatsapp, size: 24, color: AppColors.green),
              SizedBox(width: 12),
              Expanded(
                child: TitleBlock(
                  'Invite on WhatsApp',
                  lines: ['Send your friends a link to join.'],
                ),
              ),
              Icon(CueIcons.chevron, size: 18, color: AppColors.muted),
            ],
          ),
        ),
        const SectionHeader('People on CueUp'),
        results.when(
          loading: () => const SkeletonList(count: 2),
          error: (e, s) => NoConnectionView(
            onRetry: () => ref.invalidate(peopleSearchProvider(query)),
          ),
          data: (people) => people.isEmpty
              ? Text(
                  query.trim().isEmpty
                      ? 'Type a name or username to find a player.'
                      : 'No one found. Try a different name or invite them.',
                  style: AppText.caption,
                )
              : Column(
                  children: [for (final p in people) _PersonResult(person: p)],
                ),
        ),
      ],
    );
  }
}

class _PersonResult extends ConsumerWidget {
  const _PersonResult({required this.person});

  final Person person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(friendsActionsProvider);

    final Widget trailing = switch (person.relation) {
      Relation.requested => const CuePill('Requested'),
      Relation.incoming => CueButton(
        label: 'Accept',
        small: true,
        kind: CueButtonKind.green,
        onPressed: () {
          actions.accept(person.id);
          showCueToast('You and ${person.firstName} are friends');
        },
      ),
      _ => CueButton(
        label: 'Add',
        small: true,
        kind: CueButtonKind.outline,
        onPressed: () {
          actions.sendRequest(person.id);
          showCueToast('Friend request sent to ${person.firstName}');
        },
      ),
    };

    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Avatar.person(person),
          const SizedBox(width: 12),
          Expanded(
            child: TitleBlock(
              person.name,
              lines: ['@${person.handle}, ${person.city}'],
            ),
          ),
          const SizedBox(width: 12),
          trailing,
        ],
      ),
    );
  }
}
