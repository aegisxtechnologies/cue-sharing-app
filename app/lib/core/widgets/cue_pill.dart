import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

enum PillTone { neutral, green, amber, coral }

/// Small status label: "Joined", "New", "Pending", "Following".
class CuePill extends StatelessWidget {
  const CuePill(
    this.label, {
    this.tone = PillTone.neutral,
    this.dot = false,
    super.key,
  });

  final String label;
  final PillTone tone;

  /// Shows a small coloured dot before the label.
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (tone) {
      PillTone.neutral => AppColors.muted,
      PillTone.green => AppColors.green,
      PillTone.amber => AppColors.amber,
      PillTone.coral => AppColors.coral,
    };
    final Color border = switch (tone) {
      PillTone.neutral => AppColors.line,
      _ => color,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            maxLines: 1,
            style: TextStyle(
              color: color,
              fontSize: AppFontSizes.caption,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
