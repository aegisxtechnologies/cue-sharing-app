import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_chips.dart';
import '../../../core/widgets/cue_stepper.dart';
import '../../../core/widgets/cue_text_field.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/person.dart';
import '../../../data/models/post.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/feed_repository.dart';
import '../providers/feed_providers.dart';

/// 10 New post.
class ComposeScreen extends ConsumerStatefulWidget {
  const ComposeScreen({super.key});

  @override
  ConsumerState<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends ConsumerState<ComposeScreen> {
  late final TextEditingController _text = TextEditingController(
    text: ref.read(composeProvider).text,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    final c = ref.read(composeProvider);
    if (c.text.trim().isEmpty && c.kind == PostKind.text) {
      showCueToast('Write something first');
      return;
    }
    await ref.read(feedActionsProvider).publish();
    if (!mounted) return;
    context.go(Routes.feed);
    showCueToast('Posted');
  }

  @override
  Widget build(BuildContext context) {
    final compose = ref.watch(composeProvider);
    final notifier = ref.read(composeProvider.notifier);
    final me = ref.watch(meProvider);

    return AsyncScaffold<Person>(
      title: 'New post',
      close: true,
      value: me,
      onRetry: () => ref.invalidate(meProvider),
      builder: (me) => ScreenScaffold(
        title: 'New post',
        close: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: CueButton(label: 'Post', small: true, onPressed: _post),
          ),
        ],
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar.person(me),
              const SizedBox(width: 12),
              Expanded(
                child: CueTextArea(
                  controller: _text,
                  hintText: 'What happened at the table?',
                  semanticLabel: 'Post text',
                  onChanged: (v) => notifier.update((c) => c.copyWith(text: v)),
                ),
              ),
            ],
          ),
          LabeledChipGroup<PostKind>(
            label: 'Type',
            options: const [
              ChipOption(PostKind.text, 'Update'),
              ChipOption(PostKind.breakScore, 'Break'),
            ],
            selected: compose.kind,
            onSelected: (k) => notifier.update((c) => c.copyWith(kind: k)),
          ),
          if (compose.kind == PostKind.breakScore)
            CueCard(
              child: Column(
                children: [
                  const Text(
                    'Your break',
                    style: TextStyle(
                      fontSize: AppFontSizes.caption,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  CueStepper(
                    value: compose.breakValue,
                    minusLabel: 'Minus five',
                    plusLabel: 'Plus five',
                    onMinus: () => notifier.update(
                      (c) => c.copyWith(
                        breakValue: (c.breakValue - 5).clamp(5, 147),
                      ),
                    ),
                    onPlus: () => notifier.update(
                      (c) => c.copyWith(
                        breakValue: (c.breakValue + 5).clamp(5, 147),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          LabeledChipGroup<PostAudience>(
            label: 'Who can see it',
            options: const [
              ChipOption(PostAudience.friends, 'Friends'),
              ChipOption(PostAudience.clubs, 'My clubs'),
            ],
            selected: compose.audience,
            onSelected: (a) => notifier.update((c) => c.copyWith(audience: a)),
          ),
        ],
      ),
    );
  }
}
