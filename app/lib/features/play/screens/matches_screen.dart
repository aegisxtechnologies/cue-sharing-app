import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/cue_chips.dart';
import '../../../core/widgets/match_row.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/match_record.dart';
import '../../../data/providers.dart';
import '../providers/play_providers.dart';

/// 28 All matches, with All, Won and Lost filters.
class MatchesScreen extends ConsumerWidget {
  const MatchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matches = ref.watch(matchesProvider);
    final filter = ref.watch(matchFilterProvider);

    return AsyncScaffold<List<MatchRecord>>(
      title: 'Matches',
      value: matches,
      onRetry: () => ref.invalidate(matchesProvider),
      builder: (all) {
        final list = all.where((m) {
          if (!m.isConfirmed) return false;
          return switch (filter) {
            MatchFilter.all => true,
            MatchFilter.won => m.won,
            MatchFilter.lost => !m.won,
          };
        }).toList();

        return ScreenScaffold(
          title: 'Matches',
          children: [
            ChipGroup<MatchFilter>(
              options: const [
                ChipOption(MatchFilter.all, 'All'),
                ChipOption(MatchFilter.won, 'Won'),
                ChipOption(MatchFilter.lost, 'Lost'),
              ],
              selected: filter,
              onSelected: (f) => ref.read(matchFilterProvider.notifier).set(f),
            ),
            if (list.isEmpty)
              const Text('No matches here yet.', style: AppText.caption)
            else
              for (final m in list)
                MatchRow(
                  match: m,
                  onTap: () => context.push(Routes.matchDetail(m.id)),
                ),
          ],
        );
      },
    );
  }
}
