import 'package:material_ui/material_ui.dart';

import '../../data/models/person.dart';
import '../../data/models/pro_player.dart';
import '../theme/app_colors.dart';

/// A round avatar with the player's initials. The signed-in player gets a
/// green ring, everyone else a ring in their own colour.
class Avatar extends StatelessWidget {
  const Avatar({
    required this.initials,
    required this.color,
    this.size = 40,
    this.isMe = false,
    super.key,
  });

  factory Avatar.person(Person person, {double size = 40, Key? key}) {
    return Avatar(
      key: key,
      initials: person.initials,
      color: person.color,
      isMe: person.isMe,
      size: size,
    );
  }

  factory Avatar.pro(ProPlayer pro, {double size = 40, Key? key}) {
    return Avatar(
      key: key,
      initials: pro.initials,
      color: pro.color,
      size: size,
    );
  }

  final String initials;
  final Color color;
  final double size;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    // The name is always printed next to the avatar, so hide it from
    // screen readers instead of reading the initials out.
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surface2,
          border: Border.all(color: isMe ? AppColors.green : color, width: 2),
        ),
        child: Text(
          initials,
          style: TextStyle(
            fontSize: (size * 0.34).roundToDouble(),
            fontWeight: FontWeight.w700,
            color: Colors.white,
            height: 1,
          ),
        ),
      ),
    );
  }
}
