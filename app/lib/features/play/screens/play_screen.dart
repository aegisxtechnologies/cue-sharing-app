import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_pill.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/match_row.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/challenge.dart';
import '../../../data/models/match_record.dart';
import '../../../data/providers.dart';
import '../providers/play_providers.dart';
import '../widgets/dashed_circle_button.dart';

/// 15 Play. Rating, results to confirm, challenges, upcoming matches.
class PlayScreen extends ConsumerWidget {
  const PlayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(playDashboardProvider);

    return AsyncScaffold<PlayDashboard>(
      value: dashboard,
      header: const CueTabHeader(title: 'Play', actions: [NotificationBell()]),
      onRetry: () => ref.invalidate(playDashboardProvider),
      builder: (d) {
        final waiting = d.sent.isNotEmpty || d.awaiting.isNotEmpty;
        return ScreenScaffold(
          header: CueTabHeader(
            title: 'Play',
            subtitle: 'Rating ${d.me.rating}',
            actions: const [NotificationBell()],
          ),
          children: [
            StatStrip(
              items: [
                StatItem('Rating', '${d.me.rating}', color: AppColors.green),
                StatItem('Won', '${d.stats.won} of ${d.stats.played}'),
                StatItem('Best break', '${d.stats.bestBreak}'),
              ],
            ),
            for (final m in d.toConfirm) _ToConfirmCard(match: m),
            CueButton(
              label: 'New challenge',
              icon: CueIcons.bolt,
              onPressed: () => context.push(Routes.newChallenge1),
            ),
            if (d.incoming.isNotEmpty) ...[
              const SectionHeader('Challenges for you'),
              for (final c in d.incoming) _IncomingRow(challenge: c),
            ],
            if (d.upcoming.isNotEmpty) ...[
              const SectionHeader('Upcoming matches'),
              for (final c in d.upcoming) _UpcomingRow(challenge: c),
            ],
            if (waiting) ...[
              const SectionHeader('Waiting'),
              for (final c in d.sent) _SentRow(challenge: c),
              for (final m in d.awaiting) _AwaitingRow(match: m),
            ],
            SectionHeader(
              'Recent matches',
              actionLabel: 'All matches',
              onAction: () => context.push(Routes.matches),
            ),
            for (final m in d.recent)
              MatchRow(
                match: m,
                onTap: () => context.push(Routes.matchDetail(m.id)),
              ),
            SectionHeader(
              'Friends',
              actionLabel: 'See all',
              onAction: () => context.push(Routes.friends),
            ),
            Row(
              children: [
                for (final f in d.friends.take(5)) ...[
                  Semantics(
                    button: true,
                    label: f.name,
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: () => context.push(Routes.friendProfile(f.id)),
                      radius: 28,
                      child: Avatar.person(f, size: 48),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                DashedCircleButton(
                  icon: CueIcons.plus,
                  semanticLabel: 'Add friend',
                  onPressed: () => context.push(Routes.addFriend),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Amber card: the opponent entered a result and it needs the player's OK.
class _ToConfirmCard extends ConsumerWidget {
  const _ToConfirmCard({required this.match});

  final MatchRecord match;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opponent = ref.watch(personProvider(match.opponentId)).value;
    if (opponent == null) return const SizedBox.shrink();

    return CueCard(
      tone: CardTone.amber,
      onTap: () => context.push(Routes.confirmResult(match.id)),
      child: Row(
        children: [
          const Icon(CueIcons.alert, size: 22, color: AppColors.amber),
          const SizedBox(width: 12),
          Expanded(
            child: TitleBlock(
              '${opponent.firstName} entered a result',
              titleStyle: AppText.bodyStrong,
              lines: const ['Check the score and confirm it.'],
              lineColor: AppColors.amberInk,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Confirm',
            style: AppText.bodyStrong.copyWith(color: AppColors.amber),
          ),
        ],
      ),
    );
  }
}

class _IncomingRow extends ConsumerWidget {
  const _IncomingRow({required this.challenge});

  final Challenge challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opponent = ref.watch(personProvider(challenge.opponentId)).value;
    if (opponent == null) return const SkeletonList(count: 1);

    return CueCard(
      onTap: () => context.push(Routes.challengeIncoming(challenge.id)),
      child: Row(
        children: [
          Avatar.person(opponent),
          const SizedBox(width: 12),
          Expanded(
            child: TitleBlock(
              opponent.name,
              lines: [
                '${challenge.format}, best of ${challenge.frames}, '
                    '${challenge.when}',
              ],
            ),
          ),
          const SizedBox(width: 12),
          const CuePill('New', tone: PillTone.green),
        ],
      ),
    );
  }
}

class _UpcomingRow extends ConsumerWidget {
  const _UpcomingRow({required this.challenge});

  final Challenge challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opponent = ref.watch(personProvider(challenge.opponentId)).value;
    final club = ref.watch(clubProvider(challenge.clubId)).value;
    if (opponent == null || club == null) return const SkeletonList(count: 1);

    return CueCard(
      onTap: () => context.push(Routes.matchUpcoming(challenge.id)),
      child: Row(
        children: [
          Avatar.person(opponent),
          const SizedBox(width: 12),
          Expanded(
            child: TitleBlock(
              'vs ${opponent.name}',
              lines: ['${challenge.format}, ${club.name}', challenge.when],
            ),
          ),
          const Icon(CueIcons.chevron, size: 18, color: AppColors.muted),
        ],
      ),
    );
  }
}

class _SentRow extends ConsumerWidget {
  const _SentRow({required this.challenge});

  final Challenge challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opponent = ref.watch(personProvider(challenge.opponentId)).value;
    if (opponent == null) return const SkeletonList(count: 1);

    return CueCard(
      child: Row(
        children: [
          Avatar.person(opponent),
          const SizedBox(width: 12),
          Expanded(
            child: TitleBlock(
              opponent.name,
              lines: ['Challenge sent, ${challenge.when}'],
            ),
          ),
          const SizedBox(width: 12),
          const CuePill('Pending', tone: PillTone.amber, dot: true),
        ],
      ),
    );
  }
}

class _AwaitingRow extends ConsumerWidget {
  const _AwaitingRow({required this.match});

  final MatchRecord match;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opponent = ref.watch(personProvider(match.opponentId)).value;
    if (opponent == null) return const SkeletonList(count: 1);

    return CueCard(
      onTap: () => context.push(Routes.resultPending(match.id)),
      child: Row(
        children: [
          Avatar.person(opponent),
          const SizedBox(width: 12),
          Expanded(
            child: TitleBlock(
              '${match.mine}–${match.theirs} vs ${opponent.firstName}',
              lines: ['Waiting for ${opponent.firstName} to confirm'],
            ),
          ),
          const SizedBox(width: 12),
          const CuePill('Pending', tone: PillTone.amber, dot: true),
        ],
      ),
    );
  }
}
