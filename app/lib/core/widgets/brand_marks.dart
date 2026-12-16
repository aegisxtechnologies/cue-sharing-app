import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The CueUp mark: a green tile with a red and a white ball. Drawn in code
/// from the prototype's 108 x 108 SVG.
class BallMark extends StatelessWidget {
  const BallMark({this.size = 36, this.radius, super.key});

  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          radius ?? (size * 0.23).roundToDouble(),
        ),
        child: CustomPaint(
          size: Size.square(size),
          painter: _BallMarkPainter(),
        ),
      ),
    );
  }
}

class _BallMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 108;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = AppColors.green)
      ..drawCircle(
        Offset(66 * s, 42 * s),
        13 * s,
        Paint()..color = AppColors.redBall,
      )
      ..drawCircle(
        Offset(61.5 * s, 37.5 * s),
        3 * s,
        Paint()..color = const Color(0x8CFF9A90),
      )
      ..drawCircle(
        Offset(45 * s, 62 * s),
        16 * s,
        Paint()..color = Colors.white,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The mark followed by the word CueUp.
class CueUpLogo extends StatelessWidget {
  const CueUpLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'CueUp',
      excludeSemantics: true,
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BallMark(size: 36),
          SizedBox(width: 10),
          Text(
            'CueUp',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// The small snooker table on the welcome screen. Decorative.
class WelcomeTable extends StatelessWidget {
  const WelcomeTable({super.key});

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: CustomPaint(size: Size(210, 123), painter: _TablePainter()),
    );
  }
}

class _TablePainter extends CustomPainter {
  const _TablePainter();

  @override
  void paint(Canvas canvas, Size size) {
    Paint fill(Color c) => Paint()..color = c;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 210, 123),
          const Radius.circular(17.2),
        ),
        fill(const Color(0xFF4A3320)),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(12.3, 12.3, 185.4, 98.4),
          const Radius.circular(7.4),
        ),
        fill(const Color(0xFF25A85C)),
      );

    const pocket = Color(0xFF050805);
    for (final p in const [
      Offset(12.2, 12.2),
      Offset(105, 7.7),
      Offset(197.8, 12.2),
      Offset(12.2, 110.8),
      Offset(105, 115.3),
      Offset(197.8, 110.8),
    ]) {
      canvas.drawCircle(p, 11.1, fill(pocket));
    }

    const balls = [
      (Offset(110.1, 54.3), Color(0xFFF2C14E)),
      (Offset(149.6, 40.9), Color(0xFFE8604C)),
      (Offset(108.5, 53.7), Color(0xFF86B7F2)),
      (Offset(82.1, 84.1), Color(0xFFFFFFFF)),
      (Offset(89.3, 76.1), Color(0xFF6FD6A0)),
      (Offset(140.3, 41.5), Color(0xFFB58AE8)),
    ];
    for (final (offset, color) in balls) {
      canvas.drawCircle(offset, 5.5, fill(color));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Soft green glow behind the splash and welcome screens.
class GreenGlow extends StatelessWidget {
  const GreenGlow({super.key});

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // CSS `radial-gradient(circle, ...)` reaches the farthest corner,
          // which is 0.7071 of the box side.
          gradient: RadialGradient(
            radius: 0.7071,
            colors: [Color(0xFF1F7A44), Color(0x000A0A0A)],
            stops: [0, 0.7],
          ),
        ),
        child: SizedBox(width: 380, height: 380),
      ),
    );
  }
}
