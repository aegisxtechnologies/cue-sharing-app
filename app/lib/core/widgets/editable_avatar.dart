import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/models/person.dart';
import '../theme/app_colors.dart';
import '../theme/cue_icons.dart';
import 'avatar.dart';

/// A big avatar with a white camera badge in the corner. Tapping the badge
/// calls [onChangePhoto] (the screen picks and uploads the photo).
class EditableAvatar extends StatelessWidget {
  const EditableAvatar({
    required this.initials,
    this.size = 88,
    this.photoUrl,
    this.photoBytes,
    this.onChangePhoto,
    super.key,
  });

  factory EditableAvatar.person(
    Person person, {
    double size = 88,
    Uint8List? photoBytes,
    VoidCallback? onChangePhoto,
    Key? key,
  }) {
    return EditableAvatar(
      key: key,
      initials: person.initials,
      size: size,
      photoUrl: person.photoUrl,
      photoBytes: photoBytes,
      onChangePhoto: onChangePhoto,
    );
  }

  final String initials;
  final double size;
  final String? photoUrl;
  final Uint8List? photoBytes;
  final VoidCallback? onChangePhoto;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Avatar(
              initials: initials,
              color: AppColors.green,
              isMe: true,
              size: size,
              photoUrl: photoUrl,
              photoBytes: photoBytes,
            ),
            Positioned(
              right: -4,
              bottom: -4,
              child: Semantics(
                button: true,
                label: 'Change photo',
                excludeSemantics: true,
                child: InkResponse(
                  onTap: onChangePhoto,
                  radius: 24,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      CueIcons.camera,
                      size: 18,
                      color: AppColors.bg,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
