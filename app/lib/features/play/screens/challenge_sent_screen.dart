import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/providers.dart';

/// 18 Challenge sent.
class ChallengeSentScreen extends ConsumerWidget {
  const ChallengeSentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(challengeDraftProvider);
    final opponent = ref.watch(personProvider(draft.opponentId ?? '2')).value;
    final name = opponent?.firstName ?? 'Your friend';

    return ScreenScaffold(
      footer: [
        CueButton(
          label: 'New challenge',
          kind: CueButtonKind.outline,
          onPressed: () => context.pushReplacement(Routes.newChallenge1),
        ),
        CueButton(
          label: 'Back to Play',
          onPressed: () => context.go(Routes.play),
        ),
      ],
      children: [
        EmptyState(
          topPadding: 150,
          leading: Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.greenSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(CueIcons.check, size: 36, color: AppColors.green),
          ),
          title: 'Challenge sent',
          titleStyle: AppText.heading,
          message:
              '$name will get a notification. You’ll see the answer under '
              'Play.',
        ),
      ],
    );
  }
}
