import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/score_board.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/providers.dart';
import '../providers/play_providers.dart';

/// 29 Match detail.
class MatchDetailScreen extends ConsumerWidget {
  const MatchDetailScreen({required this.matchId, super.key});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(matchViewProvider(matchId));

    return AsyncScaffold<MatchView>(
      title: 'Match',
      value: view,
      onRetry: () => ref.invalidate(matchViewProvider(matchId)),
      builder: (v) {
        final m = v.match;
        return ScreenScaffold(
          title: 'Match',
          footer: [
            // Only a confirmed result counts, so only that one can be shared.
            if (m.isConfirmed)
              CueButton(
                label: 'Share to feed',
                kind: CueButtonKind.outline,
                onPressed: () async {
                  await ref.read(playActionsProvider).shareResult(m.id);
                  showCueToast('Shared to your feed');
                },
              ),
            CueButton(
              label: 'Challenge again',
              onPressed: () {
                ref
                    .read(challengeDraftProvider.notifier)
                    .startWith(v.opponent.id);
                context.push(Routes.newChallenge2);
              },
            ),
          ],
          children: [
            ScoreBoard(
              left: v.me,
              leftScore: m.mine,
              right: v.opponent,
              rightScore: m.theirs,
            ),
            KvCard(
              rows: [
                KvRow('Format', m.format),
                KvRow('Frames', 'Best of ${m.frames}'),
                KvRow('Club', v.club.name),
                KvRow('Played', m.when),
                KvRow(
                  'Your highest break',
                  m.highBreak > 0 ? '${m.highBreak}' : 'None',
                ),
                KvRow(
                  'Rating change',
                  formatDelta(m.delta),
                  valueWidget: Text(
                    formatDelta(m.delta),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: AppFontSizes.body,
                      fontWeight: FontWeight.w700,
                      color: m.delta >= 0 ? AppColors.green : AppColors.coral,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
