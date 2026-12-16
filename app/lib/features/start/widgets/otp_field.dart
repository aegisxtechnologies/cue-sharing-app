import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/cue_text_field.dart';

/// The 6-digit code field: big, centred, tabular figures.
class OtpField extends StatelessWidget {
  const OtpField({
    required this.controller,
    required this.onChanged,
    this.error = false,
    this.autofocus = true,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool error;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: 'Code',
      child: CueTextField(
        controller: controller,
        error: error,
        autofocus: autofocus,
        hintText: '······',
        semanticLabel: '6-digit code',
        maxLength: kOtpLength,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(
          fontFamily: AppText.family,
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: 14,
          color: Colors.white,
          fontFeatures: AppText.tabular,
        ),
        onChanged: onChanged,
      ),
    );
  }
}
