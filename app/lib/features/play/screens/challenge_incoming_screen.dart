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
import '../../../core/widgets/screen_scaffold.dart';
import '../providers/play_providers.dart';
import '../sheets/decline_sheet.dart';
import '../widgets/person_hero_card.dart';

/// 19 Challenge for you.
class ChallengeIncomingScreen extends ConsumerWidget {
  const ChallengeIncomingScreen({required this.challengeId, super.key});

  final String challengeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(challengeViewProvider(challengeId));

    return AsyncScaffold<ChallengeView>(
      title: 'Challenge',
      value: view,
      onRetry: () => ref.invalidate(challengeViewProvider(challengeId)),
      builder: (v) {
        final c = v.challenge;
        return ScreenScaffold(
          title: 'Challenge',
          footer: [
            CueButton(
              label: 'Decline',
              kind: CueButtonKind.danger,
              onPressed: () => showDeclineSheet(
                context,
                challengeId: c.id,
                opponent: v.opponent,
              ),
            ),
            CueButton(
              label: 'Accept',
              kind: CueButtonKind.green,
              icon: CueIcons.check,
              onPressed: () async {
                await ref.read(playActionsProvider).accept(c.id);
                if (!context.mounted) return;
                context.go(Routes.play);
                showCueToast('Accepted. Enter the result after you play.');
              },
            ),
          ],
          children: [
            PersonHeroCard(
              person: v.opponent,
              title: v.opponent.name,
              child: Text(
                'wants to play you. You’re ${v.headToHead.won}–'
                '${v.headToHead.lost} so far.',
                textAlign: TextAlign.center,
                style: AppText.bodyMuted,
              ),
            ),
            KvCard(
              rows: [
                KvRow('Format', c.format),
                KvRow('Frames', 'Best of ${c.frames}'),
                KvRow('Club', v.club.name),
                KvRow('When', c.when),
              ],
            ),
            if (c.message.isNotEmpty)
              CueCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(CueIcons.chat, size: 20, color: AppColors.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        c.message,
                        style: AppText.large.copyWith(color: AppColors.body),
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
