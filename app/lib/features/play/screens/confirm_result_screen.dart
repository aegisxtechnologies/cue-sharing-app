import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/score_board.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../providers/play_providers.dart';
import '../sheets/dispute_sheet.dart';

/// 25 Confirm a result. Confirming changes both ratings.
class ConfirmResultScreen extends ConsumerWidget {
  const ConfirmResultScreen({required this.matchId, super.key});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(matchViewProvider(matchId));

    return AsyncScaffold<MatchView>(
      title: 'Confirm result',
      value: view,
      onRetry: () => ref.invalidate(matchViewProvider(matchId)),
      builder: (v) {
        final m = v.match;
        return ScreenScaffold(
          title: 'Confirm result',
          footer: [
            CueButton(
              label: 'Dispute',
              kind: CueButtonKind.danger,
              onPressed: () => showDisputeSheet(context, matchId: m.id),
            ),
            CueButton(
              label: 'Confirm',
              kind: CueButtonKind.green,
              icon: CueIcons.check,
              onPressed: () async {
                await ref.read(playActionsProvider).confirm(m.id);
                if (!context.mounted) return;
                context.go(Routes.play);
                context.push(Routes.resultConfirmed(m.id));
              },
            ),
          ],
          children: [
            Text(
              '${v.opponent.firstName} entered this score for your match.',
              style: AppText.bodyMuted,
            ),
            ScoreBoard(
              left: v.me,
              leftScore: m.mine,
              right: v.opponent,
              rightScore: m.theirs,
            ),
            KvCard(
              rows: [
                KvRow('Format', m.format),
                KvRow('Club', v.club.name),
                KvRow(
                  'Highest break entered',
                  m.highBreak > 0 ? '${m.highBreak}' : 'None',
                ),
              ],
            ),
            const Text(
              'Is this right? Confirming changes both ratings.',
              style: AppText.bodyMuted,
            ),
          ],
        );
      },
    );
  }
}
