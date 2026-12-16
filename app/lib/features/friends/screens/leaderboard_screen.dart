import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../providers/friends_providers.dart';

/// 35 Friends leaderboard.
class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(leaderboardProvider);

    return AsyncScaffold<List<LeaderboardEntry>>(
      title: 'Friends leaderboard',
      value: board,
      onRetry: () => ref.invalidate(leaderboardProvider),
      builder: (entries) => ScreenScaffold(
        title: 'Friends leaderboard',
        children: [
          for (final e in entries) _Row(entry: e),
          const Text(
            'Ratings update after both players confirm a result.',
            textAlign: TextAlign.center,
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final p = entry.person;
    final name = p.isMe ? 'You' : p.name;

    return CueCard(
      tone: p.isMe ? CardTone.green : CardTone.neutral,
      semanticLabel: 'Number ${entry.rank}, $name, rating ${p.rating}',
      child: ExcludeSemantics(
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '${entry.rank}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppText.tabular,
                  color: entry.rank <= 3 ? AppColors.yellow : AppColors.muted,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Avatar.person(p),
            const SizedBox(width: 12),
            Expanded(child: TitleBlock(name, lines: [p.city])),
            Text(
              '${p.rating}',
              style: TextStyle(
                fontSize: AppFontSizes.title,
                fontWeight: FontWeight.w700,
                fontFeatures: AppText.tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
