import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/moderation.dart';
import '../providers/moderation_providers.dart';

/// Moderation. Not in the Phase 1 design: an internal tool, shown in Settings
/// only to moderators (players listed at admins/{uid} in the Firebase
/// console). The rules refuse all of this to anyone else.
class ModerationScreen extends ConsumerWidget {
  const ModerationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(openReportsProvider);
    final disputes = ref.watch(disputesProvider);
    final suggestions = ref.watch(clubSuggestionsProvider);
    final actions = ref.read(moderationActionsProvider);

    Future<void> run(Future<void> Function() action, String done) async {
      try {
        await action();
        showCueToast(done);
      } on Object {
        showCueToast('That did not work. Try again.');
      }
    }

    return ScreenScaffold(
      title: 'Moderation',
      children: [
        const SectionHeader('Reports'),
        _Section<ModerationReport>(
          value: reports,
          empty: 'No open reports.',
          item: (r) => CueCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TitleBlock(
                  r.reason,
                  lines: [
                    r.targetText,
                    'Reported by ${r.reporterName}, ${r.when}',
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (r.targetIsPost) ...[
                      Expanded(
                        child: CueButton(
                          label: 'Remove post',
                          kind: CueButtonKind.danger,
                          small: true,
                          onPressed: () =>
                              run(() => actions.removePost(r), 'Post removed'),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: CueButton(
                        label: 'Mark resolved',
                        kind: CueButtonKind.outline,
                        small: true,
                        onPressed: () => run(
                          () => actions.resolveReport(r.id),
                          'Report resolved',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SectionHeader('Disputed results'),
        _Section<ModerationDispute>(
          value: disputes,
          empty: 'No disputes.',
          item: (d) => CueCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TitleBlock(
                  '${d.enteredByName} entered ${d.score}',
                  lines: ['${d.disputedByName}: ${d.reason}', d.when],
                ),
                const SizedBox(height: 8),
                CueButton(
                  label: 'Mark handled',
                  kind: CueButtonKind.outline,
                  small: true,
                  onPressed: () =>
                      run(() => actions.closeDispute(d.id), 'Dispute closed'),
                ),
              ],
            ),
          ),
        ),
        const SectionHeader('Club suggestions'),
        _Section<ClubSuggestion>(
          value: suggestions,
          empty: 'No suggestions.',
          item: (s) => CueCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TitleBlock(
                  s.name,
                  lines: [
                    [s.area, s.city].where((x) => x.isNotEmpty).join(', '),
                    if (s.ownerPhone.isNotEmpty) 'Owner: ${s.ownerPhone}',
                    'From ${s.suggestedByName}, ${s.when}',
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: CueButton(
                        label: 'Add club',
                        kind: CueButtonKind.green,
                        small: true,
                        onPressed: () => run(
                          () => actions.approveSuggestion(s),
                          'Club added',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CueButton(
                        label: 'Dismiss',
                        kind: CueButtonKind.outline,
                        small: true,
                        onPressed: () => run(
                          () => actions.dismissSuggestion(s.id),
                          'Suggestion dismissed',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Section<T> extends StatelessWidget {
  const _Section({
    required this.value,
    required this.empty,
    required this.item,
  });

  final AsyncValue<List<T>> value;
  final String empty;
  final Widget Function(T) item;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(12),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, s) => const Text(
        'Could not load this. Check you are a moderator.',
        style: AppText.bodyMuted,
      ),
      data: (list) => list.isEmpty
          ? Text(empty, style: AppText.bodyMuted)
          : Column(
              children: [
                for (final x in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: item(x),
                  ),
              ],
            ),
    );
  }
}
