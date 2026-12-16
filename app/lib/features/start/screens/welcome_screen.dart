import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/brand_marks.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_text_field.dart';
import '../../../core/widgets/cue_toast.dart';
import '../providers/start_providers.dart';

/// 02 Welcome and phone number. Phone number sign-in only (+92).
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(phoneProvider),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final digits = _controller.text.replaceAll(RegExp(r'\D'), '');
    if (!isValidMobile(digits)) {
      showCueToast('Enter your 10-digit mobile number');
      return;
    }
    ref.read(phoneProvider.notifier).set(digits);
    ref.read(otpCodeProvider.notifier).set('');
    await ref.read(startActionsProvider).sendOtp();
    if (!mounted) return;
    context.push(Routes.otp);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          const Positioned(left: -120, top: -120, child: GreenGlow()),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const CueUpLogo(),
                        const Spacer(),
                        Center(
                          child: Transform.rotate(
                            angle: -8 * math.pi / 180,
                            child: const WelcomeTable(),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Semantics(
                          header: true,
                          child: const Text(
                            'Challenge your friends.\nKeep the score.',
                            style: AppText.display,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Log every frame, climb your rating and find clubs '
                          'near you.',
                          style: AppText.bodyMuted,
                        ),
                        const SizedBox(height: 14),
                        LabeledField(
                          label: 'Mobile number',
                          child: CueTextField(
                            controller: _controller,
                            prefixText: '+92',
                            hintText: '3XX XXXXXXX',
                            semanticLabel: 'Mobile number, after +92',
                            keyboardType: TextInputType.phone,
                            maxLength: 10,
                            textInputAction: TextInputAction.done,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onSubmitted: (_) => _sendCode(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        CueButton(label: 'Send code', onPressed: _sendCode),
                        const SizedBox(height: 14),
                        const Center(
                          child: Text(
                            'By continuing you accept the Terms and Privacy '
                            'Policy.',
                            textAlign: TextAlign.center,
                            style: AppText.caption,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
