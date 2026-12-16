import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/match_record.dart';
import '../../data/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'async_body.dart';
import 'avatar.dart';
import 'cue_card.dart';
import 'list_widgets.dart';

/// One finished match: the opponent, the format and club, and the score.
class MatchRow extends ConsumerWidget {
  const MatchRow({required this.match, required this.onTap, super.key});

  final MatchRecord match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opponent = ref.watch(personProvider(match.opponentId)).value;
    final club = ref.watch(clubProvider(match.clubId)).value;
    if (opponent == null || club == null) {
      return const SkeletonList(count: 1);
    }

    final scoreColor = match.won ? AppColors.green : AppColors.coral;
    return CueCard(
      onTap: onTap,
      semanticLabel:
          '${match.won ? 'Won' : 'Lost'} ${match.mine} to ${match.theirs} '
          'against ${opponent.name}, ${match.when}',
      child: ExcludeSemantics(
        child: Row(
          children: [
            Avatar.person(opponent),
            const SizedBox(width: 12),
            Expanded(
              child: TitleBlock(
                'vs ${opponent.name}',
                lines: ['${match.format} at ${club.name}, ${match.when}'],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${match.mine}–${match.theirs}',
                  style: TextStyle(
                    fontSize: AppFontSizes.title,
                    fontWeight: FontWeight.w700,
                    color: scoreColor,
                    fontFeatures: AppText.tabular,
                  ),
                ),
                Text(match.won ? 'Won' : 'Lost', style: AppText.caption),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
