import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../theme/cue_icons.dart';
import 'cue_card.dart';

/// Section title with an optional green action on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {this.actionLabel, this.onAction, super.key});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final hasAction = actionLabel != null;
    return Padding(
      padding: EdgeInsets.only(top: hasAction ? 0 : 8),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: hasAction ? 48 : 0),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: AppText.largeSemi),
              ),
            ),
            if (hasAction)
              InkWell(
                onTap: onAction,
                borderRadius: BorderRadius.circular(AppRadii.small),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.only(left: 12),
                  alignment: Alignment.centerRight,
                  child: Text(
                    actionLabel!,
                    style: const TextStyle(
                      color: AppColors.green,
                      fontSize: AppFontSizes.body,
                      fontWeight: FontWeight.w600,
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

/// A bold 16 px title with muted 12 px lines under it.
class TitleBlock extends StatelessWidget {
  const TitleBlock(
    this.title, {
    this.lines = const [],
    this.titleStyle,
    this.lineColor,
    this.firstLineColor,
    super.key,
  });

  final String title;
  final List<String> lines;
  final TextStyle? titleStyle;
  final Color? lineColor;

  /// Colour of the first line only, for rows whose first line is the main
  /// fact (a pro's title) and the rest is detail (their city).
  final Color? firstLineColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: titleStyle ?? AppText.largeStrong),
        for (var i = 0; i < lines.length; i++)
          Text(
            lines[i],
            style: AppText.caption.copyWith(
              color: i == 0 ? (firstLineColor ?? lineColor) : lineColor,
            ),
          ),
      ],
    );
  }
}

/// A list row with a bottom border, min height 64. Used for lists of people
/// and for settings.
class CueListRow extends StatelessWidget {
  const CueListRow({
    required this.title,
    this.subtitle,
    this.leading,
    this.leadingIcon,
    this.trailing,
    this.showChevron = true,
    this.onTap,
    this.border = true,
    this.boldTitle = false,
    super.key,
  });

  /// Names of people are bold. Settings-style rows are regular.
  final bool boldTitle;
  final String title;
  final String? subtitle;
  final Widget? leading;
  final IconData? leadingIcon;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final lead =
        leading ??
        (leadingIcon == null
            ? null
            : Icon(leadingIcon, size: 22, color: AppColors.muted));
    final tail =
        trailing ??
        (showChevron
            ? const Icon(CueIcons.chevron, size: 18, color: AppColors.muted)
            : null);

    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        decoration: BoxDecoration(
          border: border
              ? const Border(bottom: BorderSide(color: AppColors.line))
              : null,
        ),
        child: Row(
          children: [
            if (lead != null) ...[lead, const SizedBox(width: 14)],
            Expanded(
              child: TitleBlock(
                title,
                lines: [?subtitle],
                titleStyle: boldTitle ? AppText.largeStrong : AppText.large,
              ),
            ),
            if (tail != null) ...[const SizedBox(width: 14), tail],
          ],
        ),
      ),
    );
  }
}

/// A label on the left, a value on the right. Used in detail cards.
class KvRow extends StatelessWidget {
  const KvRow(
    this.label,
    this.value, {
    this.valueWidget,
    this.last = false,
    super.key,
  });

  final String label;
  final String value;

  /// Replaces [value] when the value needs its own colour.
  final Widget? valueWidget;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.body.copyWith(color: AppColors.muted)),
          const SizedBox(width: 16),
          Expanded(
            child:
                valueWidget ??
                Text(
                  value,
                  textAlign: TextAlign.right,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w500),
                ),
          ),
        ],
      ),
    );
  }
}

/// A card holding [KvRow]s.
class KvCard extends StatelessWidget {
  const KvCard({required this.rows, super.key});

  final List<KvRow> rows;

  @override
  Widget build(BuildContext context) {
    return CueCard(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            KvRow(
              rows[i].label,
              rows[i].value,
              valueWidget: rows[i].valueWidget,
              last: i == rows.length - 1,
            ),
        ],
      ),
    );
  }
}

class StatItem {
  const StatItem(this.label, this.value, {this.color, this.small = false});

  final String label;
  final String value;
  final Color? color;
  final bool small;
}

/// The strip of two or three figures: rating, won, best break.
class StatStrip extends StatelessWidget {
  const StatStrip({required this.items, super.key});

  final List<StatItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.medium),
        border: Border.all(color: AppColors.line),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  indent: 10,
                  endIndent: 10,
                  color: AppColors.line,
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(items[i].label, style: AppText.caption),
                      Text(
                        items[i].value,
                        style: TextStyle(
                          fontSize: items[i].small ? 14 : 16,
                          fontWeight: FontWeight.w600,
                          color: items[i].color ?? Colors.white,
                          fontFeatures: AppText.tabular,
                          height: items[i].small ? 1.5 : 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
