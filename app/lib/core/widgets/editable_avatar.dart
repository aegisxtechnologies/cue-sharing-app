import 'package:material_ui/material_ui.dart';

import '../../data/models/person.dart';
import '../theme/app_colors.dart';
import '../theme/cue_icons.dart';
import 'avatar.dart';
import 'cue_toast.dart';

/// A big avatar with a white camera badge in the corner. The photo upload
/// itself arrives with Cloud Storage in the Firebase phase.
class EditableAvatar extends StatelessWidget {
  const EditableAvatar({required this.initials, this.size = 88, super.key});

  factory EditableAvatar.person(Person person, {double size = 88, Key? key}) {
    return EditableAvatar(key: key, initials: person.initials, size: size);
  }

  final String initials;
  final double size;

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
            ),
            Positioned(
              right: -4,
              bottom: -4,
              child: Semantics(
                button: true,
                label: 'Change photo',
                excludeSemantics: true,
                child: InkResponse(
                  onTap: () => showCueToast('Opens your photos'),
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
