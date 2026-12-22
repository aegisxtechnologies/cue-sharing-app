import 'package:flutter/foundation.dart';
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
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/score_board.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/firebase/firebase_bootstrap.dart' show kUseFirebase;
import '../providers/play_providers.dart';

/// 24 Waiting for confirmation. The rating has not changed yet.
class ResultPendingScreen extends ConsumerWidget {
  const ResultPendingScreen({required this.matchId, super.key});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(matchViewProvider(matchId));

    return AsyncScaffold<MatchView>(
      title: 'Result',
      value: view,
      onRetry: () => ref.invalidate(matchViewProvider(matchId)),
      builder: (v) {
        final name = v.opponent.firstName;
        return ScreenScaffold(
          title: 'Result',
          footer: [
            CueButton(
              label: 'Remind $name',
              kind: CueButtonKind.outline,
              onPressed: () => showCueToast('Reminders aren’t available yet'),
            ),
            CueButton(
              label: 'Back to Play',
              onPressed: () => context.go(Routes.play),
            ),
          ],
          children: [
            CueCard(
              tone: CardTone.amber,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(CueIcons.clock, size: 22, color: AppColors.amber),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TitleBlock(
                      'Waiting for $name',
                      titleStyle: AppText.bodyStrong,
                      lines: [
                        'Your rating changes once $name confirms the score.',
                      ],
                      lineColor: AppColors.amberInk,
                    ),
                  ),
                ],
              ),
            ),
            ScoreBoard(
              left: v.me,
              leftScore: v.match.mine,
              right: v.opponent,
              rightScore: v.match.theirs,
            ),
            // The real opponent confirms on their own phone. This button
            // exists only in debug builds on the sample data, to try the flow
            // alone. On Firebase only the opponent can confirm.
            if (kDebugMode && !kUseFirebase)
              CueButton(
                label: 'Simulate: opponent confirms',
                kind: CueButtonKind.outline,
                small: true,
                onPressed: () async {
                  await ref
                      .read(playActionsProvider)
                      .simulateOpponentConfirm(matchId);
                  if (!context.mounted) return;
                  context.go(Routes.play);
                  context.push(Routes.resultConfirmed(matchId));
                },
              ),
          ],
        );
      },
    );
  }
}
