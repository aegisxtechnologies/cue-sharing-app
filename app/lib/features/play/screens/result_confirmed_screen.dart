import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/score_board.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../providers/play_providers.dart';

/// 27 Result confirmed. The rating has changed.
class ResultConfirmedScreen extends ConsumerWidget {
  const ResultConfirmedScreen({required this.matchId, super.key});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(matchViewProvider(matchId));

    return AsyncScaffold<MatchView>(
      value: view,
      onRetry: () => ref.invalidate(matchViewProvider(matchId)),
      builder: (v) {
        final m = v.match;
        final won = m.won;
        final deltaColor = m.delta >= 0 ? AppColors.green : AppColors.coral;

        return ScreenScaffold(
          footer: [
            CueButton(
              label: 'Back to Play',
              kind: CueButtonKind.outline,
              onPressed: () => context.go(Routes.play),
            ),
            CueButton(
              label: 'Share to feed',
              onPressed: () async {
                await ref.read(playActionsProvider).shareResult(m.id);
                showCueToast('Shared to your feed');
              },
            ),
          ],
          children: [
            EmptyState(
              topPadding: 56,
              leading: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: won ? AppColors.greenSoft : AppColors.surface2,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  won ? CueIcons.trophy : CueIcons.check,
                  size: 34,
                  color: won ? AppColors.green : Colors.white,
                ),
              ),
              title: won ? 'You won' : 'Result saved',
              titleStyle: AppText.heading,
              message: '',
            ),
            ScoreBoard(
              left: v.me,
              leftScore: m.mine,
              right: v.opponent,
              rightScore: m.theirs,
            ),
            StatStrip(
              items: [
                StatItem(
                  'Rating change',
                  formatDelta(m.delta),
                  color: deltaColor,
                ),
                StatItem('New rating', '${v.me.rating}'),
              ],
            ),
          ],
        );
      },
    );
  }
}
