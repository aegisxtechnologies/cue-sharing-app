import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The three-segment bar at the top of the onboarding screens.
class StepProgress extends StatelessWidget {
  const StepProgress({required this.step, this.total = 3, super.key});

  /// 1-based. Segments up to and including [step] are green.
  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step $step of $total',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 1; i <= total; i++) ...[
            if (i > 1) const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: i <= step ? AppColors.green : AppColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
