import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_stepper.dart';
import '../../../core/widgets/cue_text_field.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../providers/play_providers.dart';

/// 23 Enter result. Count the frames each player won.
class EnterResultScreen extends ConsumerStatefulWidget {
  const EnterResultScreen({required this.challengeId, super.key});

  final String challengeId;

  @override
  ConsumerState<EnterResultScreen> createState() => _EnterResultScreenState();
}

class _EnterResultScreenState extends ConsumerState<EnterResultScreen> {
  late final TextEditingController _highBreak = TextEditingController(
    text: ref.read(resultEntryProvider).highBreak,
  );

  @override
  void dispose() {
    _highBreak.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final entry = ref.read(resultEntryProvider);
    if (entry.mine == entry.theirs) {
      showCueToast('A match can’t end in a draw. Check the frames.');
      return;
    }
    final match = await ref
        .read(playActionsProvider)
        .submitResult(widget.challengeId);
    if (!mounted) return;
    context.go(Routes.play);
    context.push(Routes.resultPending(match.id));
  }

  @override
  Widget build(BuildContext context) {
    final entry = ref.watch(resultEntryProvider);
    final notifier = ref.read(resultEntryProvider.notifier);
    final view = ref.watch(challengeViewProvider(widget.challengeId));

    return AsyncScaffold<ChallengeView>(
      title: 'Enter result',
      value: view,
      onRetry: () => ref.invalidate(challengeViewProvider(widget.challengeId)),
      builder: (v) {
        final name = v.opponent.firstName;
        return ScreenScaffold(
          title: 'Enter result',
          footer: [CueButton(label: 'Submit result', onPressed: _submit)],
          children: [
            Text(
              '${v.challenge.format}, best of ${v.challenge.frames}. Count the '
              'frames each player won.',
              style: AppText.bodyMuted,
            ),
            CueCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 20),
              child: Row(
                children: [
                  Expanded(
                    child: _FrameCounter(
                      label: 'You',
                      value: entry.mine,
                      onChanged: (n) =>
                          notifier.update((e) => e.copyWith(mine: n)),
                    ),
                  ),
                  Expanded(
                    child: _FrameCounter(
                      label: name,
                      value: entry.theirs,
                      onChanged: (n) =>
                          notifier.update((e) => e.copyWith(theirs: n)),
                    ),
                  ),
                ],
              ),
            ),
            LabeledField(
              label: 'Your highest break (optional)',
              child: CueTextField(
                controller: _highBreak,
                icon: CueIcons.flame,
                hintText: 'For example 52',
                semanticLabel: 'Your highest break, optional',
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 3,
                onChanged: (t) =>
                    notifier.update((e) => e.copyWith(highBreak: t)),
              ),
            ),
            CueCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(CueIcons.info, size: 20, color: AppColors.muted),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '$name has to confirm this score before it counts and '
                      'your rating changes.',
                      style: AppText.caption,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FrameCounter extends StatelessWidget {
  const _FrameCounter({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: AppText.caption),
        const SizedBox(height: 8),
        CueStepper(
          value: value,
          minusLabel: 'Minus one for $label',
          plusLabel: 'Plus one for $label',
          onMinus: () => onChanged((value - 1).clamp(0, 9)),
          onPlus: () => onChanged((value + 1).clamp(0, 9)),
        ),
      ],
    );
  }
}
