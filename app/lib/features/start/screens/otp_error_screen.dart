import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/cue_icons.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../core/widgets/list_widgets.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../providers/start_providers.dart';
import '../widgets/otp_field.dart';

/// 04 Wrong code.
class OtpErrorScreen extends ConsumerStatefulWidget {
  const OtpErrorScreen({super.key});

  @override
  ConsumerState<OtpErrorScreen> createState() => _OtpErrorScreenState();
}

class _OtpErrorScreenState extends ConsumerState<OtpErrorScreen> {
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(otpCodeProvider),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _tryAgain() async {
    // Going back to the code screen with an empty field is the "try again".
    ref.read(otpCodeProvider.notifier).set('');
    context.pushReplacement(Routes.otp);
  }

  void _resend() {
    ref.read(otpCodeProvider.notifier).set('');
    showCueToast('New code sent');
    context.pushReplacement(Routes.otp);
  }

  Future<void> _onChanged(String value) async {
    ref.read(otpCodeProvider.notifier).set(value);
    if (!isCompleteOtp(value)) return;
    final ok = await ref.read(startActionsProvider).verify();
    if (!mounted) return;
    if (ok) context.pushReplacement(Routes.profileSetup);
  }

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      title: 'Enter the code',
      footer: [CueButton(label: 'Try again', onPressed: _tryAgain)],
      children: [
        const CueCard(
          tone: CardTone.coral,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(CueIcons.alert, size: 22, color: AppColors.coral),
              SizedBox(width: 12),
              Expanded(
                child: TitleBlock(
                  'That code is wrong',
                  lines: ['Check the SMS and enter the 6 digits again.'],
                  titleStyle: AppText.bodyStrong,
                  lineColor: AppColors.coralInk,
                ),
              ),
            ],
          ),
        ),
        OtpField(
          controller: _controller,
          error: true,
          autofocus: false,
          onChanged: _onChanged,
        ),
        CueLinkButton(label: 'Send a new code', onPressed: _resend),
      ],
    );
  }
}
