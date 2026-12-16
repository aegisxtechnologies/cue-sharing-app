import 'package:material_ui/material_ui.dart';

import '../theme/app_text.dart';

/// Centered illustration, title, message and optional actions.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    required this.message,
    this.leading,
    this.actions = const [],
    this.topPadding = 36,
    this.titleStyle,
    super.key,
  });

  /// Defaults to 18 px semi-bold. Result screens use the 22 px heading.
  final TextStyle? titleStyle;
  final String title;
  final String message;
  final Widget? leading;
  final List<Widget> actions;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(12, topPadding, 12, 0),
      child: Column(
        children: [
          if (leading != null) ...[leading!, const SizedBox(height: 10)],
          Semantics(
            header: true,
            child: Text(title, style: titleStyle ?? AppText.title),
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 270),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: AppText.large.copyWith(color: AppText.bodyMuted.color),
              ),
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 18),
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              actions[i],
            ],
          ],
        ],
      ),
    );
  }
}
