import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/models/person.dart';
import '../../data/models/pro_player.dart';
import '../theme/app_colors.dart';

/// A round avatar with the player's photo, or their initials when there is
/// none. The signed-in player gets a green ring, everyone else a ring in
/// their own colour.
class Avatar extends StatelessWidget {
  const Avatar({
    required this.initials,
    required this.color,
    this.size = 40,
    this.isMe = false,
    this.photoUrl,
    this.photoBytes,
    super.key,
  });

  factory Avatar.person(Person person, {double size = 40, Key? key}) {
    return Avatar(
      key: key,
      initials: person.initials,
      color: person.color,
      isMe: person.isMe,
      size: size,
      photoUrl: person.photoUrl,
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
  final String? photoUrl;

  /// A photo picked but not uploaded yet (profile setup).
  final Uint8List? photoBytes;

  @override
  Widget build(BuildContext context) {
    // The name is always printed next to the avatar, so hide it from
    // screen readers instead of reading the initials out.
    final ImageProvider? photo = photoBytes != null
        ? MemoryImage(photoBytes!)
        : (photoUrl != null && photoUrl!.isNotEmpty)
        ? NetworkImage(photoUrl!)
        : null;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surface2,
          border: Border.all(color: isMe ? AppColors.green : color, width: 2),
          image: photo == null
              ? null
              : DecorationImage(
                  image: photo,
                  fit: BoxFit.cover,
                  // A photo that fails to load leaves the plain circle.
                  onError: (_, _) {},
                ),
        ),
        child: photo != null
            ? null
            : Text(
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
