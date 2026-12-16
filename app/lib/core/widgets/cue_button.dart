import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

enum CueButtonKind {
  /// White fill, dark text. The main action.
  primary,

  /// Green fill. Marks the affirmative action, such as Accept or Confirm.
  green,

  /// Transparent with a grey border.
  outline,

  /// Transparent with a coral border. Decline, cancel, dispute, delete.
  danger,
}

/// Button from the prototype. Height 50, or 48 when [small]. Radius 12.
///
/// In a column it fills the width. In a row, wrap it in [Expanded].
class CueButton extends StatelessWidget {
  const CueButton({
    required this.label,
    required this.onPressed,
    this.kind = CueButtonKind.primary,
    this.icon,
    this.small = false,
    this.semanticLabel,
    super.key,
  });

  /// Read out by screen readers. Needed when [label] is empty and the button
  /// is only an icon.
  final String? semanticLabel;
  final String label;
  final VoidCallback? onPressed;
  final CueButtonKind kind;
  final IconData? icon;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final (Color fill, Color ink, Color border) = switch (kind) {
      CueButtonKind.primary => (Colors.white, AppColors.bg, Colors.transparent),
      CueButtonKind.green => (
        AppColors.green,
        AppColors.onGreen,
        Colors.transparent,
      ),
      CueButtonKind.outline => (
        Colors.transparent,
        Colors.white,
        AppColors.line2,
      ),
      CueButtonKind.danger => (
        Colors.transparent,
        AppColors.coral,
        AppColors.coral,
      ),
    };

    final enabled = onPressed != null;
    final height = small ? 48.0 : 50.0;
    final fontSize = small ? AppFontSizes.body : AppFontSizes.large;

    final row = Row(
      mainAxisSize: small ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) Icon(icon, size: 20, color: ink),
        if (icon != null && label.isNotEmpty) const SizedBox(width: 8),
        if (label.isNotEmpty)
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: ink,
                height: 1.2,
              ),
            ),
          ),
      ],
    );

    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: semanticLabel,
        child: Material(
          color: fill,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.small),
            side: BorderSide(color: border),
          ),
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              height: height,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: small ? 14 : 24),
                child: row,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Text-only green link, 48 dp tall. Used for "Send a new code".
class CueLinkButton extends StatelessWidget {
  const CueLinkButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(AppRadii.small),
      child: SizedBox(
        height: 48,
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.green,
              fontSize: AppFontSizes.body,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
