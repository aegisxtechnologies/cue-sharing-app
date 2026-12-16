import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

enum CardTone { neutral, amber, coral, green }

/// The standard surface: 1 px line, radius 16, padding 12.
class CueCard extends StatelessWidget {
  const CueCard({
    required this.child,
    this.onTap,
    this.tone = CardTone.neutral,
    this.padding = const EdgeInsets.all(12),
    this.background,
    this.semanticLabel,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final CardTone tone;
  final EdgeInsetsGeometry padding;
  final Color? background;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final (Color fill, Color border) = switch (tone) {
      CardTone.neutral => (AppColors.surface, AppColors.line),
      CardTone.amber => (AppColors.amberSoft, AppColors.amber),
      CardTone.coral => (AppColors.coralSoft, AppColors.coral),
      CardTone.green => (AppColors.surface, AppColors.green),
    };

    final content = Padding(padding: padding, child: child);

    Widget card = Material(
      color: background ?? fill,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.large),
        side: BorderSide(color: border),
      ),
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );

    if (semanticLabel != null) {
      card = Semantics(container: true, label: semanticLabel, child: card);
    }
    return card;
  }
}
