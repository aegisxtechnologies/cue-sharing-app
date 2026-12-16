import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The 48 x 28 switch from the prototype. Purely visual. Put it inside a
/// tappable row so the whole row is the touch target.
class CueSwitch extends StatelessWidget {
  const CueSwitch({required this.value, super.key});

  final bool value;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 150);

    return Semantics(
      toggled: value,
      child: AnimatedContainer(
        duration: duration,
        width: 48,
        height: 28,
        decoration: BoxDecoration(
          color: value ? AppColors.green : AppColors.line,
          borderRadius: BorderRadius.circular(14),
        ),
        child: AnimatedAlign(
          duration: duration,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
