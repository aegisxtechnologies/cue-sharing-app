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
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../core/widgets/step_progress.dart';
import '../../../data/models/club.dart';
import '../../../data/providers.dart';
import '../providers/start_providers.dart';

/// 06 Where do you play? Step 3 of 4.
class PickClubScreen extends ConsumerWidget {
  const PickClubScreen({super.key});

  /// Clubs in the player's city first, then up to two from elsewhere.
  List<Club> _visible(List<Club> all, String city) {
    if (city == 'Other') return all;
    return [
      ...all.where((c) => c.city == city),
      ...all.where((c) => c.city != city).take(2),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubs = ref.watch(clubsProvider);
    final city = ref.watch(registrationProvider.select((r) => r.city));
    final picked = ref.watch(pickedClubsProvider);

    return AsyncScaffold<List<Club>>(
      title: 'Where do you play?',
      value: clubs,
      onRetry: () => ref.invalidate(clubsProvider),
      builder: (all) => ScreenScaffold(
        title: 'Where do you play?',
        footer: [
          CueButton(
            label: 'Skip for now',
            kind: CueButtonKind.outline,
            onPressed: () => context.push(Routes.findFriends),
          ),
          CueButton(
            label: 'Continue',
            onPressed: () => context.push(Routes.findFriends),
          ),
        ],
        children: [
          const StepProgress(step: 3, total: 4),
          const Text(
            'Pick the clubs you play at. You can change this later.',
            style: AppText.bodyMuted,
          ),
          for (final club in _visible(all, city))
            _ClubChoice(
              club: club,
              selected: picked.contains(club.id),
              onTap: () => ref
                  .read(pickedClubsProvider.notifier)
                  .update(
                    (s) => s.contains(club.id)
                        ? ({...s}..remove(club.id))
                        : {...s, club.id},
                  ),
            ),
        ],
      ),
    );
  }
}

class _ClubChoice extends StatelessWidget {
  const _ClubChoice({
    required this.club,
    required this.selected,
    required this.onTap,
  });

  final Club club;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: selected,
      child: CueCard(
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: selected ? AppColors.green : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: selected ? AppColors.green : AppColors.line2,
                  width: 2,
                ),
              ),
              child: selected
                  ? const Icon(
                      CueIcons.check,
                      size: 16,
                      color: AppColors.onGreen,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TitleBlock(
                club.name,
                lines: ['${club.area}, ${club.city}'],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
