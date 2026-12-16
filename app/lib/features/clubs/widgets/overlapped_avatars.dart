import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/avatar.dart';
import '../../../data/models/person.dart';

/// A row of small avatars, each overlapping the last.
class OverlappedAvatars extends StatelessWidget {
  const OverlappedAvatars({required this.people, this.size = 32, super.key});

  final List<Person> people;
  final double size;

  @override
  Widget build(BuildContext context) {
    final step = size - 10;
    return SizedBox(
      width: people.isEmpty ? 0 : step * (people.length - 1) + size + 4,
      height: size + 4,
      child: Stack(
        children: [
          for (var i = 0; i < people.length; i++)
            Positioned(
              left: i * step,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 2),
                ),
                child: Avatar.person(people[i], size: size),
              ),
            ),
        ],
      ),
    );
  }
}
