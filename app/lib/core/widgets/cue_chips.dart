import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

class ChipOption<T> {
  const ChipOption(this.value, this.label);

  final T value;
  final String label;
}

/// One filter or choice chip. Height 40. Selected: green border and fill.
class CueChip extends StatelessWidget {
  const CueChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.greenSoft : Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? AppColors.green : AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          // No `alignment` here: a Container with one grows to the full
          // width it is offered, so chips in a Wrap would stretch.
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: AppFontSizes.body,
                    color: selected ? AppColors.greenInk : Colors.white,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A wrapping group of single-choice chips. 8 dp between chips across and
/// 12 dp between lines, so touch targets never touch.
class ChipGroup<T> extends StatelessWidget {
  const ChipGroup({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<ChipOption<T>> options;
  final T? selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 12,
      children: [
        for (final o in options)
          CueChip(
            label: o.label,
            selected: o.value == selected,
            onTap: () => onSelected(o.value),
          ),
      ],
    );
  }
}

/// A labelled group of chips, like "Format" above the three red counts.
class LabeledChipGroup<T> extends StatelessWidget {
  const LabeledChipGroup({
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final String label;
  final List<ChipOption<T>> options;
  final T? selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: AppFontSizes.caption,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 8),
        ChipGroup<T>(
          options: options,
          selected: selected,
          onSelected: onSelected,
        ),
      ],
    );
  }
}
