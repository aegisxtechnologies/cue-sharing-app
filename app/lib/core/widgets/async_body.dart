import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'cue_card.dart';
import 'no_connection_view.dart';

/// Shows [builder] when the data is ready, a skeleton while it loads and the
/// "No connection" state when it fails.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({
    required this.value,
    required this.builder,
    this.onRetry,
    this.loading,
    super.key,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;
  final Widget? loading;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: builder,
      loading: () => loading ?? const SkeletonList(),
      error: (error, stackTrace) => NoConnectionView(onRetry: onRetry ?? () {}),
    );
  }
}

/// A grey bar that stands in for text or an image while data loads. It
/// shimmers unless the system asks for reduced motion.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    this.width,
    this.height = 14,
    this.circle = false,
    this.radius = 8,
    super.key,
  });

  final double? width;
  final double height;
  final bool circle;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: widget.circle
                  ? null
                  : BorderRadius.circular(widget.radius),
              gradient: LinearGradient(
                begin: Alignment(-2 + t * 4, 0),
                end: Alignment(-1 + t * 4, 0),
                colors: const [
                  AppColors.surface2,
                  Color(0xFF2A2A2A),
                  AppColors.surface2,
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Three loading cards, used while a list loads.
class SkeletonList extends StatelessWidget {
  const SkeletonList({this.count = 3, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      liveRegion: true,
      child: Column(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            const CueCard(
              child: Row(
                children: [
                  SkeletonBox(width: 40, height: 40, circle: true),
                  SizedBox(width: 12),
                  Expanded(child: SkeletonBox()),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
