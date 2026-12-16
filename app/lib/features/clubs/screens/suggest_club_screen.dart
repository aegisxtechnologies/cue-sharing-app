import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_chips.dart';
import '../../../core/widgets/cue_text_field.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../providers/clubs_providers.dart';

const _cities = ['Karachi', 'Lahore', 'Islamabad', 'Rawalpindi', 'Other'];

/// 39 Suggest a club. Clubs are checked before they appear.
class SuggestClubScreen extends ConsumerStatefulWidget {
  const SuggestClubScreen({super.key});

  @override
  ConsumerState<SuggestClubScreen> createState() => _SuggestClubScreenState();
}

class _SuggestClubScreenState extends ConsumerState<SuggestClubScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _area = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  String _city = 'Karachi';

  @override
  void dispose() {
    _name.dispose();
    _area.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_name.text.trim().isEmpty) {
      showCueToast('Enter the club name');
      return;
    }
    await ref
        .read(clubsActionsProvider)
        .suggest(
          name: _name.text.trim(),
          area: _area.text.trim(),
          city: _city,
          ownerPhone: _phone.text.trim(),
        );
    if (!mounted) return;
    context.go(Routes.clubs);
    showCueToast('Thanks. We’ll review the club soon.');
  }

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      title: 'Suggest a club',
      footer: [CueButton(label: 'Send for review', onPressed: _send)],
      children: [
        const Text(
          'We check each club before it appears. Club owners can claim their '
          'page later.',
          style: AppText.bodyMuted,
        ),
        LabeledField(
          label: 'Club name',
          child: CueTextField(
            controller: _name,
            icon: CueIcons.club,
            hintText: 'For example Royal Cue Club',
            semanticLabel: 'Club name',
            textInputAction: TextInputAction.next,
          ),
        ),
        LabeledField(
          label: 'Area',
          child: CueTextField(
            controller: _area,
            icon: CueIcons.pin,
            hintText: 'For example Johar Town',
            semanticLabel: 'Area',
            textInputAction: TextInputAction.next,
          ),
        ),
        LabeledChipGroup<String>(
          label: 'City',
          options: [for (final c in _cities) ChipOption(c, c)],
          selected: _city,
          onSelected: (c) => setState(() => _city = c),
        ),
        LabeledField(
          label: 'Owner’s phone (optional)',
          child: CueTextField(
            controller: _phone,
            icon: CueIcons.phone,
            hintText: '03XX XXXXXXX',
            semanticLabel: 'Owner’s phone, optional',
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
          ),
        ),
      ],
    );
  }
}
