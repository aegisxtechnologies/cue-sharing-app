import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_pill.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../core/widgets/step_progress.dart';
import '../../../data/models/person.dart';
import '../../../data/providers.dart';
import '../providers/start_providers.dart';

/// 07 Find your friends. Step 3 of 3. Done goes to the feed.
class FindFriendsScreen extends ConsumerWidget {
  const FindFriendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suggestions = ref.watch(suggestionsProvider);

    return AsyncScaffold<List<Person>>(
      title: 'Find your friends',
      value: suggestions,
      onRetry: () => ref.invalidate(suggestionsProvider),
      builder: (people) => ScreenScaffold(
        title: 'Find your friends',
        footer: [
          CueButton(
            label: 'Done',
            onPressed: () async {
              await ref.read(startActionsProvider).finishOnboarding();
              if (context.mounted) context.go(Routes.feedEmpty);
            },
          ),
        ],
        children: [
          const StepProgress(step: 3),
          CueCard(
            onTap: () => showCueToast('Opens WhatsApp with your invite link'),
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
          CueCard(
            onTap: () => showCueToast('Asks for contacts permission'),
            child: const Row(
              children: [
                Icon(CueIcons.contacts, size: 24, color: AppColors.muted),
                SizedBox(width: 12),
                Expanded(
                  child: TitleBlock(
                    'Find friends in your contacts',
                    lines: [
                      'We only match contacts who already use CueUp. Nothing is shared.',
                    ],
                  ),
                ),
                Icon(CueIcons.chevron, size: 18, color: AppColors.muted),
              ],
            ),
          ),
          const SectionHeader('People you may know'),
          for (final p in people) _SuggestionRow(person: p),
        ],
      ),
    );
  }
}

class _SuggestionRow extends ConsumerWidget {
  const _SuggestionRow({required this.person});

  final Person person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
              lines: ['${person.city}, rating ${person.rating}'],
            ),
          ),
          if (person.relation == Relation.requested)
            const CuePill('Requested')
          else
            CueButton(
              label: 'Add',
              small: true,
              kind: CueButtonKind.outline,
              onPressed: () {
                ref.read(startActionsProvider).sendRequest(person.id);
                showCueToast('Friend request sent to ${person.firstName}');
              },
            ),
        ],
      ),
    );
  }
}
