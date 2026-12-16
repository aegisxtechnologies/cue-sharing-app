import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_pill.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../providers/play_providers.dart';
import '../sheets/cancel_sheet.dart';
import '../widgets/person_hero_card.dart';

/// 21 Upcoming match.
class MatchUpcomingScreen extends ConsumerWidget {
  const MatchUpcomingScreen({required this.challengeId, super.key});

  final String challengeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(challengeViewProvider(challengeId));

    return AsyncScaffold<ChallengeView>(
      title: 'Upcoming match',
      value: view,
      onRetry: () => ref.invalidate(challengeViewProvider(challengeId)),
      builder: (v) {
        final c = v.challenge;
        return ScreenScaffold(
          title: 'Upcoming match',
          footer: [
            CueButton(
              label: 'Cancel match',
              kind: CueButtonKind.danger,
              onPressed: () => showCancelSheet(context, challengeId: c.id),
            ),
            CueButton(
              label: 'Enter result',
              onPressed: () => context.push(Routes.enterResult(c.id)),
            ),
          ],
          children: [
            PersonHeroCard(
              person: v.opponent,
              title: 'vs ${v.opponent.name}',
              child: CuePill(c.when, tone: PillTone.amber, dot: true),
            ),
            KvCard(
              rows: [
                KvRow('Format', c.format),
                KvRow('Frames', 'Best of ${c.frames}'),
                KvRow('Club', v.club.name),
                KvRow('Area', '${v.club.area}, ${v.club.city}'),
              ],
            ),
          ],
        );
      },
    );
  }
}
