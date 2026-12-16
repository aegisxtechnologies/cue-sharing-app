import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Single-line input from the prototype: 56 dp tall, radius 12, optional
/// leading icon or prefix such as "+92".
class CueTextField extends StatelessWidget {
  const CueTextField({
    this.controller,
    this.hintText,
    this.icon,
    this.prefixText,
    this.error = false,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.textAlign = TextAlign.start,
    this.style,
    this.maxLength,
    this.autofocus = false,
    this.semanticLabel,
    this.textInputAction,
    super.key,
  });

  final TextEditingController? controller;
  final String? hintText;
  final IconData? icon;
  final String? prefixText;
  final bool error;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextAlign textAlign;
  final TextStyle? style;
  final int? maxLength;
  final bool autofocus;
  final String? semanticLabel;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.small),
        border: Border.all(color: error ? AppColors.coral : AppColors.line),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: AppColors.muted),
            const SizedBox(width: 10),
          ],
          if (prefixText != null) ...[
            Container(
              padding: const EdgeInsets.only(right: 10),
              decoration: const BoxDecoration(
                border: Border(right: BorderSide(color: AppColors.line)),
              ),
              child: Text(
                prefixText!,
                style: const TextStyle(
                  fontSize: AppFontSizes.large,
                  color: AppColors.muted,
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Semantics(
              label: semanticLabel,
              child: TextField(
                controller: controller,
                autofocus: autofocus,
                keyboardType: keyboardType,
                inputFormatters: inputFormatters,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                textAlign: textAlign,
                maxLength: maxLength,
                textInputAction: textInputAction,
                cursorColor: AppColors.green,
                style:
                    style ??
                    const TextStyle(
                      fontSize: AppFontSizes.large,
                      color: Colors.white,
                    ),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  counterText: '',
                  hintText: hintText,
                  hintStyle: (style ?? const TextStyle()).copyWith(
                    fontSize: AppFontSizes.large,
                    color: AppColors.placeholder,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A label above a field, like "Full name". 12 px muted.
class LabeledField extends StatelessWidget {
  const LabeledField({required this.label, required this.child, super.key});

  final String label;
  final Widget child;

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
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

/// Multi-line input, min height 120.
class CueTextArea extends StatelessWidget {
  const CueTextArea({
    this.controller,
    this.hintText,
    this.onChanged,
    this.semanticLabel,
    super.key,
  });

  final TextEditingController? controller;
  final String? hintText;
  final ValueChanged<String>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        minLines: 4,
        maxLines: 8,
        cursorColor: AppColors.green,
        style: const TextStyle(
          fontSize: AppFontSizes.large,
          color: Colors.white,
          height: 1.4,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(
            fontSize: AppFontSizes.large,
            color: AppColors.placeholder,
          ),
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.small),
            borderSide: const BorderSide(color: AppColors.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.small),
            borderSide: const BorderSide(color: AppColors.line2),
          ),
        ),
      ),
    );
  }
}
