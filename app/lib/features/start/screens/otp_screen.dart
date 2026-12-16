import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../providers/start_providers.dart';
import '../widgets/otp_field.dart';

/// 03 Enter the code. Any 6 digits work in the mock. 000000 is the wrong-code
/// case.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(otpCodeProvider),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = ref.read(otpCodeProvider);
    if (!isCompleteOtp(code)) {
      showCueToast('Enter the 6-digit code');
      return;
    }
    final ok = await ref.read(startActionsProvider).verify();
    if (!mounted) return;
    context.pushReplacement(ok ? Routes.profileSetup : Routes.otpError);
  }

  void _onChanged(String value) {
    ref.read(otpCodeProvider.notifier).set(value);
    if (isCompleteOtp(value)) _verify();
  }

  @override
  Widget build(BuildContext context) {
    final phone = ref.watch(phoneProvider);
    return ScreenScaffold(
      title: 'Enter the code',
      footer: [CueButton(label: 'Verify', onPressed: _verify)],
      children: [
        Text(
          'We sent a 6-digit code by SMS to +92 '
          '${phone.isEmpty ? '3XX XXXXXXX' : phone}.',
          style: AppText.bodyMuted,
        ),
        OtpField(controller: _controller, onChanged: _onChanged),
        const Center(
          child: Text('Send a new code in 0:42', style: AppText.caption),
        ),
      ],
    );
  }
}
