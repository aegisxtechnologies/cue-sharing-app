import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/brand_marks.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../data/providers.dart';
import '../providers/start_providers.dart';

/// 02 Welcome and phone number. Phone number sign-in only (+92).
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool _busy = false;

  Future<void> _signIn() async {
    if (_busy) return;
    setState(() => _busy = true);
    bool signedIn;
    try {
      signedIn = await ref.read(startActionsProvider).signInWithGoogle();
    } catch (_) {
      if (mounted) showCueToast('Could not sign in. Try again.');
      signedIn = false;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (!signedIn) return;
    // A returning player already has a profile and skips setup.
    var hasProfile = false;
    try {
      hasProfile = await ref.read(authRepositoryProvider).hasProfile();
    } catch (_) {}
    if (!mounted) return;
    if (hasProfile) {
      context.go(Routes.feed);
    } else {
      context.push(Routes.profileSetup);
    }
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
                        CueButton(
                          label: 'Continue with Google',
                          onPressed: _signIn,
                        ),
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
