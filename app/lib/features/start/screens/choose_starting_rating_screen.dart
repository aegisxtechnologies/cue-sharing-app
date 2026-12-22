import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../core/widgets/step_progress.dart';
import '../../../data/models/person.dart';
import '../providers/start_providers.dart';

/// Starting rating selection. Step 2 of 4.
class ChooseStartingRatingScreen extends ConsumerWidget {
  const ChooseStartingRatingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      registrationProvider.select(
        (registration) => registration.startingRating,
      ),
    );

    return ScreenScaffold(
      title: 'Starting rating',
      footer: [
        CueButton(
          label: 'Continue',
          onPressed: selected == null
              ? null
              : () => context.push(Routes.pickClub),
        ),
      ],
      children: [
        const StepProgress(step: 2, total: 4),
        const Text(
          'Pick the tier that best matches your current snooker level. '
          'Your rating changes after confirmed matches.',
          style: AppText.bodyMuted,
        ),
        RadioGroup<StartingRating>(
          groupValue: selected,
          onChanged: (rating) {
            if (rating == null) return;
            ref
                .read(registrationProvider.notifier)
                .update((draft) => draft.copyWith(startingRating: rating));
          },
          child: Column(
            children: [
              for (final rating in StartingRating.values)
                RadioListTile<StartingRating>(
                  value: rating,
                  title: Text(rating.label),
                  secondary: Text(
                    '${rating.elo} Elo',
                    style: AppText.bodyMuted,
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
