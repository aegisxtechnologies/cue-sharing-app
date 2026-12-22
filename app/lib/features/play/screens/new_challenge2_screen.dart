import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_chips.dart';
import '../../../core/widgets/cue_text_field.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/club.dart';
import '../../../data/models/person.dart';
import '../../../data/providers.dart';
import '../providers/play_providers.dart';

const _formats = ['15 reds', '10 reds', '6 reds'];
const _whens = ['Tonight', 'Tomorrow', 'This weekend'];

/// 17 Set up the match.
class NewChallenge2Screen extends ConsumerStatefulWidget {
  const NewChallenge2Screen({super.key});

  @override
  ConsumerState<NewChallenge2Screen> createState() =>
      _NewChallenge2ScreenState();
}

class _NewChallenge2ScreenState extends ConsumerState<NewChallenge2Screen> {
  late final TextEditingController _message = TextEditingController(
    text: ref.read(challengeDraftProvider).message,
  );

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    await ref.read(playActionsProvider).sendChallenge();
    if (!mounted) return;
    // Back to Play underneath, so Back on the next screen lands there.
    context.go(Routes.play);
    context.push(Routes.challengeSent);
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(challengeDraftProvider);
    final notifier = ref.read(challengeDraftProvider.notifier);
    final opponent = ref.watch(personProvider(draft.opponentId ?? '2'));
    final clubs = ref.watch(clubsProvider);
    final me = ref.watch(meProvider);

    return AsyncScaffold<(Person?, List<Club>, Person)>(
      title: 'Set up the match',
      value: zip3(opponent, clubs, me),
      onRetry: () => ref.invalidate(clubsProvider),
      builder: (data) {
        final (opp, allClubs, me) = data;
        final choices = allClubs
            .where((c) => c.joined || c.city == me.city)
            .toList();
        // The draft starts with a club id from the sample data. When that club
        // is not one of the choices (always the case on Firebase), pick the
        // first real one, so the club on screen is the club that is sent.
        if (!choices.any((c) => c.id == draft.clubId)) {
          final fallback = choices.isEmpty ? '' : choices.first.id;
          if (draft.clubId != fallback) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) notifier.setClub(fallback);
            });
          }
        }

        return ScreenScaffold(
          title: 'Set up the match',
          footer: [CueButton(label: 'Send challenge', onPressed: _send)],
          children: [
            if (opp != null)
              CueCard(
                child: Row(
                  children: [
                    Avatar.person(opp, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TitleBlock(
                        opp.name,
                        lines: ['Rating ${opp.rating}, ${opp.city}'],
                      ),
                    ),
                  ],
                ),
              ),
            LabeledChipGroup<String>(
              label: 'Format',
              options: [for (final f in _formats) ChipOption(f, f)],
              selected: draft.format,
              onSelected: (v) => notifier.update((d) => d.copyWith(format: v)),
            ),
            LabeledChipGroup<int>(
              label: 'Frames',
              options: const [
                ChipOption(1, 'Best of 1'),
                ChipOption(3, 'Best of 3'),
                ChipOption(5, 'Best of 5'),
              ],
              selected: draft.frames,
              onSelected: (v) => notifier.update((d) => d.copyWith(frames: v)),
            ),
            LabeledChipGroup<String>(
              label: 'Where',
              options: [for (final c in choices) ChipOption(c.id, c.name)],
              selected: draft.clubId,
              onSelected: (v) => notifier.update((d) => d.copyWith(clubId: v)),
            ),
            LabeledChipGroup<String>(
              label: 'When',
              options: [for (final w in _whens) ChipOption(w, w)],
              selected: draft.when,
              onSelected: (v) => notifier.update((d) => d.copyWith(when: v)),
            ),
            LabeledField(
              label: 'Message (optional)',
              child: CueTextField(
                controller: _message,
                hintText: 'Say something before the match',
                semanticLabel: 'Message, optional',
                onChanged: (v) =>
                    notifier.update((d) => d.copyWith(message: v)),
              ),
            ),
          ],
        );
      },
    );
  }
}
