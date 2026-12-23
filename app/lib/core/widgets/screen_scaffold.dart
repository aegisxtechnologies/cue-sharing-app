import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../theme/cue_icons.dart';

/// Puts [gap] dp between each widget. Mirrors the prototype's flex `gap`.
List<Widget> spaced(Iterable<Widget> children, {double gap = 12}) {
  final list = children.toList();
  return [
    for (var i = 0; i < list.length; i++) ...[
      if (i > 0) SizedBox(height: gap),
      list[i],
    ],
  ];
}

/// A 48 dp round icon button. 48 dp is the minimum touch target.
class CueIconButton extends StatelessWidget {
  const CueIconButton({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.size = 24,
    this.color,
    this.showDot = false,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final double size;
  final Color? color;

  /// A small coral dot in the corner, for unread notifications.
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onPressed,
        radius: 24,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: size, color: color ?? Colors.white),
              if (showDot)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: AppColors.coral,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.bg, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Title row with a back or close button, for detail screens.
class CueAppBar extends StatelessWidget {
  const CueAppBar({
    required this.title,
    this.actions = const [],
    this.close = false,
    this.onBack,
    super.key,
  });

  final String title;
  final List<Widget> actions;

  /// Shows an X instead of an arrow, for screens that open from below.
  final bool close;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          // The icon sits 8 dp from the edge, so the touch target starts at
          // the screen edge. The prototype uses a -8 margin for the same.
          CueIconButton(
            icon: close ? CueIcons.close : CueIcons.back,
            semanticLabel: close ? 'Close' : 'Back',
            onPressed:
                onBack ??
                () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/play');
                  }
                },
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.title.copyWith(letterSpacing: -0.18),
              ),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Title row for the five tab screens: a 22 px title, optional caption and
/// actions on the right.
class CueTabHeader extends StatelessWidget {
  const CueTabHeader({
    required this.title,
    this.subtitle,
    this.actions = const [],
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: AppText.heading),
                ),
                if (subtitle != null) Text(subtitle!, style: AppText.caption),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// The frame every screen shares: a header, a scrolling body that spaces its
/// children 12 dp apart, and an optional footer with buttons.
class ScreenScaffold extends StatelessWidget {
  const ScreenScaffold({
    required this.children,
    this.title,
    this.header,
    this.actions = const [],
    this.close = false,
    this.onBack,
    this.footer = const [],
    this.footerBar,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 24),
    this.gap = 12,
    this.onRefresh,
    super.key,
  });

  /// Pull down to read the screen's data again, when set.
  final Future<void> Function()? onRefresh;

  /// Detail-screen title. Shows a back button. Ignored if [header] is set.
  final String? title;

  /// A custom header, used by the tab screens.
  final Widget? header;
  final List<Widget> actions;
  final bool close;
  final VoidCallback? onBack;
  final List<Widget> children;

  /// Footer buttons. Equal width, 10 dp apart.
  final List<Widget> footer;

  /// A footer with custom content, such as a text field and a button.
  /// Used instead of [footer].
  final Widget? footerBar;
  final EdgeInsets padding;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final head =
        header ??
        (title == null
            ? null
            : CueAppBar(
                title: title!,
                actions: actions,
                close: close,
                onBack: onBack,
              ));

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            if (head != null)
              Padding(
                padding: EdgeInsets.fromLTRB(header == null ? 8 : 16, 0, 16, 0),
                child: head,
              ),
            Expanded(
              child: onRefresh == null
                  ? ListView(
                      padding: padding,
                      children: spaced(children, gap: gap),
                    )
                  : RefreshIndicator(
                      onRefresh: onRefresh!,
                      color: AppColors.green,
                      backgroundColor: AppColors.surface2,
                      child: ListView(
                        // Pulls even when the list is shorter than the screen.
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: padding,
                        children: spaced(children, gap: gap),
                      ),
                    ),
            ),
            if (footerBar != null)
              CueFooterBar(child: footerBar!)
            else if (footer.isNotEmpty)
              CueFooter(children: footer),
          ],
        ),
      ),
    );
  }
}

/// The frame of a footer: a top border and 16 dp padding.
class CueFooterBar extends StatelessWidget {
  const CueFooterBar({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: const BoxDecoration(
        color: AppColors.bg,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: child,
    );
  }
}

/// Footer bar with equal-width buttons.
class CueFooter extends StatelessWidget {
  const CueFooter({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return CueFooterBar(
      child: Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: children[i]),
          ],
        ],
      ),
    );
  }
}
