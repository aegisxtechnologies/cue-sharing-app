import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/photo_picker.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/async_scaffold.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_chips.dart';
import '../../../core/widgets/cue_text_field.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/editable_avatar.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../data/models/person.dart';
import '../../../data/providers.dart';
import '../providers/profile_providers.dart';

/// 43 Edit profile.
class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncScaffold<Person>(
      title: 'Edit profile',
      value: ref.watch(meProvider),
      onRetry: () => ref.invalidate(meProvider),
      builder: (me) => _EditProfileForm(me: me),
    );
  }
}

class _EditProfileForm extends ConsumerStatefulWidget {
  const _EditProfileForm({required this.me});

  final Person me;

  @override
  ConsumerState<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends ConsumerState<_EditProfileForm> {
  late final TextEditingController _name = TextEditingController(
    text: widget.me.name,
  );
  late final TextEditingController _handle = TextEditingController(
    text: widget.me.handle,
  );
  late String _city = widget.me.city;

  @override
  void dispose() {
    _name.dispose();
    _handle.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final router = GoRouter.of(context);
    final name = _name.text.trim().isEmpty ? widget.me.name : _name.text.trim();
    if (name != widget.me.name) {
      final badName = nameProblem(name);
      if (badName != null) {
        showCueToast(badName);
        return;
      }
    }
    final handle = _handle.text.trim().isEmpty
        ? widget.me.handle
        : _handle.text.trim().toLowerCase();
    // A username that is not changing is not checked again, so a player whose
    // older username would not pass today can still save the rest.
    if (handle != widget.me.handle) {
      final problem = usernameProblem(handle);
      if (problem != null) {
        showCueToast(problem);
        return;
      }
      final free = await ref
          .read(profileRepositoryProvider)
          .isUsernameFree(handle);
      if (!free) {
        showCueToast('That username is taken. Try another.');
        return;
      }
    }
    await ref
        .read(profileActionsProvider)
        .save(name: name, handle: handle, city: _city);
    if (router.canPop()) router.pop();
    showCueToast('Profile saved');
  }

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      title: 'Edit profile',
      footer: [CueButton(label: 'Save changes', onPressed: _save)],
      children: [
        EditableAvatar.person(
          widget.me,
          onChangePhoto: () async {
            final bytes = await pickProfilePhoto();
            if (bytes == null) return;
            try {
              await ref.read(profileActionsProvider).setPhoto(bytes);
              showCueToast('Photo saved');
            } on Object catch (e) {
              showCueToast(e.toString());
            }
          },
        ),
        LabeledField(
          label: 'Full name',
          child: CueTextField(
            controller: _name,
            semanticLabel: 'Full name',
            textInputAction: TextInputAction.next,
          ),
        ),
        LabeledField(
          label: 'Username',
          child: CueTextField(
            controller: _handle,
            semanticLabel: 'Username',
            textInputAction: TextInputAction.done,
          ),
        ),
        LabeledChipGroup<String>(
          label: 'City',
          options: [for (final c in kProfileCities) ChipOption(c, c)],
          selected: _city,
          onSelected: (c) => setState(() => _city = c),
        ),
      ],
    );
  }
}
