import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/brand_marks.dart';
import '../../../data/providers.dart';

/// 01 Splash. Moves on to the welcome screen by itself, or when tapped. A
/// player who is already signed in goes straight to the feed.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bar = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1800), _next);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect reduced motion: no moving bar.
    if (MediaQuery.disableAnimationsOf(context)) {
      _bar.stop();
    } else if (!_bar.isAnimating) {
      _bar.repeat();
    }
  }

  Future<void> _next() async {
    if (!mounted) return;
    final auth = ref.read(authRepositoryProvider);
    var route = Routes.welcome;
    if (auth.isSignedIn) {
      try {
        // Signed in but never finished profile setup: finish it first.
        route = await auth.hasProfile() ? Routes.feed : Routes.profileSetup;
      } catch (_) {
        route = Routes.feed;
      }
    }
    if (!mounted) return;
    context.go(route);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _bar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _next,
        child: Semantics(
          label: 'CueUp is loading',
          child: Stack(
            alignment: Alignment.center,
            children: [
              const GreenGlow(),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const BallMark(size: 120, radius: 28),
                  const SizedBox(height: 20),
                  Text(
                    'CueUp',
                    style: AppText.display.copyWith(letterSpacing: -0.56),
                  ),
                  const SizedBox(height: 44),
                  _LoadingBar(animation: _bar),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingBar extends StatelessWidget {
  const _LoadingBar({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 96,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.line,
          borderRadius: BorderRadius.circular(2),
        ),
        clipBehavior: Clip.antiAlias,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) {
            // The green piece is 40% wide and slides across.
            final x = -1 + animation.value * 3.5;
            return FractionallySizedBox(
              alignment: Alignment(x, 0),
              widthFactor: 0.4,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.green,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
