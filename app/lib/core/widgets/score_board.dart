import 'package:material_ui/material_ui.dart';

import '../../data/models/person.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'avatar.dart';
import 'cue_card.dart';

/// Two players and their frame score. The winner's number is green. Uses
/// tabular figures so the digits do not jump.
class ScoreBoard extends StatelessWidget {
  const ScoreBoard({
    required this.left,
    required this.leftScore,
    required this.right,
    required this.rightScore,
    super.key,
  });

  final Person left;
  final int leftScore;
  final Person right;
  final int rightScore;

  String _name(Person p) => p.isMe ? 'You' : p.firstName;

  @override
  Widget build(BuildContext context) {
    Color scoreColor(int mine, int other) =>
        mine > other ? AppColors.green : Colors.white;

    return Semantics(
      container: true,
      label: 'Score. ${_name(left)} $leftScore, ${_name(right)} $rightScore.',
      excludeSemantics: true,
      child: CueCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Side(person: left, name: _name(left)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$leftScore',
                  style: AppText.number(
                    44,
                    color: scoreColor(leftScore, rightScore),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '–',
                  style: AppText.number(
                    44,
                    color: AppColors.line2,
                  ).copyWith(fontWeight: FontWeight.w400),
                ),
                const SizedBox(width: 12),
                Text(
                  '$rightScore',
                  style: AppText.number(
                    44,
                    color: scoreColor(rightScore, leftScore),
                  ),
                ),
              ],
            ),
            _Side(person: right, name: _name(right)),
          ],
        ),
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({required this.person, required this.name});

  final Person person;
  final String name;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Avatar.person(person, size: 52),
          const SizedBox(height: 6),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
