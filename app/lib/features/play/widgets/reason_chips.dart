import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/cue_chips.dart';

/// Single-choice reasons shown inside a sheet, such as why a challenge is
/// declined or what is wrong with a score. [onChanged] gets the chosen reason
/// so the sheet can send it.
class ReasonChips extends StatefulWidget {
  const ReasonChips({required this.reasons, this.onChanged, super.key});

  final List<String> reasons;
  final ValueChanged<String>? onChanged;

  @override
  State<ReasonChips> createState() => _ReasonChipsState();
}

class _ReasonChipsState extends State<ReasonChips> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    return ChipGroup<String>(
      options: [for (final r in widget.reasons) ChipOption(r, r)],
      selected: _selected,
      onSelected: (r) {
        setState(() => _selected = r);
        widget.onChanged?.call(r);
      },
    );
  }
}
