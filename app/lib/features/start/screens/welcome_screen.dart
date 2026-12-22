import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/links.dart';
import '../../../core/widgets/brand_marks.dart';
import '../../../core/widgets/cue_button.dart';
import '../../../core/widgets/cue_toast.dart';
import '../../../data/firebase/firebase_bootstrap.dart' show kEmulatorHost;
import '../../../data/providers.dart';
import '../providers/start_providers.dart';

/// 02 Welcome. Google sign-in only.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool _busy = false;

  Future<void> _signIn([String? testPlayer]) async {
    if (_busy) return;
    setState(() => _busy = true);
    bool signedIn;
    try {
      final start = ref.read(startActionsProvider);
      signedIn = testPlayer == null
          ? await start.signInWithGoogle()
          : await start.signInAsTestPlayer(testPlayer);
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
      ref.invalidate(registrationProvider);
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
                        // Only when the app runs against the local test
                        // database (see firebase/tests/README): Google
                        // sign-in cannot work there.
                        if (kEmulatorHost.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          const Text(
                            'Local test database: sign in as a test player',
                            style: AppText.caption,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              for (final name in const [
                                'ali',
                                'bob',
                                'cara',
                                'dan',
                              ]) ...[
                                Expanded(
                                  child: CueButton(
                                    label: name,
                                    kind: CueButtonKind.outline,
                                    onPressed: () => _signIn(name),
                                  ),
                                ),
                                if (name != 'dan') const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ],
                        const SizedBox(height: 2),
                        const _LegalLine(),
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

/// "By continuing you accept the Terms and Privacy Policy." Both names open
/// the hosted pages. Each link is a full 48 dp touch target.
class _LegalLine extends StatelessWidget {
  const _LegalLine();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text('By continuing you accept the ', style: AppText.caption),
        _LegalLink(label: 'Terms', uri: Links.terms),
        const Text(' and ', style: AppText.caption),
        _LegalLink(label: 'Privacy Policy', uri: Links.privacy),
        const Text('.', style: AppText.caption),
      ],
    );
  }
}

class _LegalLink extends StatelessWidget {
  const _LegalLink({required this.label, required this.uri});

  final String label;
  final Uri uri;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => openLink(uri),
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AppText.caption.copyWith(
                  color: AppColors.text,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
