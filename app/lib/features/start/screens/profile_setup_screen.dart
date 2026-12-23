import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/photo_picker.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_chips.dart';
import '../../../core/widgets/cue_text_field.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/editable_avatar.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../core/widgets/step_progress.dart';
import '../../../data/providers.dart';
import '../providers/start_providers.dart';

/// 05 Create your profile. Step 1 of 4.
class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  late final TextEditingController _name = TextEditingController(
    text: ref.read(registrationProvider).name,
  );
  late final TextEditingController _handle = TextEditingController(
    text: ref.read(registrationProvider).handle,
  );

  @override
  void dispose() {
    _name.dispose();
    _handle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reg = ref.watch(registrationProvider);
    final notifier = ref.read(registrationProvider.notifier);

    return ScreenScaffold(
      title: 'Your profile',
      footer: [
        CueButton(
          label: 'Continue',
          onPressed: () async {
            final badName = nameProblem(reg.name);
            if (badName != null) {
              showCueToast(badName);
              return;
            }
            final problem = usernameProblem(reg.handle);
            if (problem != null) {
              showCueToast(problem);
              return;
            }
            // Tell the player now, not after the last step.
            final free = await ref
                .read(profileRepositoryProvider)
                .isUsernameFree(reg.handle);
            if (!context.mounted) return;
            if (!free) {
              showCueToast('That username is taken. Try another.');
              return;
            }
            context.push(Routes.chooseStartingRating);
          },
        ),
      ],
      children: [
        const StepProgress(step: 1, total: 4),
        EditableAvatar(
          initials: _initials(reg.name),
          photoBytes: reg.photoBytes,
          onChangePhoto: () async {
            final bytes = await pickProfilePhoto();
            if (bytes != null) {
              notifier.update((r) => r.copyWith(photoBytes: bytes));
            }
          },
        ),
        LabeledField(
          label: 'Full name',
          child: CueTextField(
            controller: _name,
            hintText: 'Your name',
            semanticLabel: 'Full name',
            textInputAction: TextInputAction.next,
            onChanged: (v) => notifier.update((r) => r.copyWith(name: v)),
          ),
        ),
        LabeledField(
          label: 'Username',
          child: CueTextField(
            controller: _handle,
            hintText: 'username',
            semanticLabel: 'Username',
            textInputAction: TextInputAction.done,
            onChanged: (v) => notifier.update((r) => r.copyWith(handle: v)),
          ),
        ),
        LabeledChipGroup<String>(
          label: 'City',
          options: [for (final c in kProfileCities) ChipOption(c, c)],
          selected: reg.city,
          onSelected: (c) => notifier.update((r) => r.copyWith(city: c)),
        ),
      ],
    );
  }

  String _initials(String name) {
    final letters = name
        .split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0])
        .join();
    return letters.isEmpty ? 'Y' : letters;
  }
}
