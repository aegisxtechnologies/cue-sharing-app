import 'package:flutter/painting.dart';

/// Design tokens. Values come from the `:root` variables and a few inline
/// colours in `prototype/CueUp-Phase1-screens.html`.
abstract final class AppColors {
  static const Color bg = Color(0xFF0A0A0A);
  static const Color surface = Color(0xFF141414);
  static const Color surface2 = Color(0xFF1E1E1E);
  static const Color line = Color(0xFF2C2C2C);
  static const Color line2 = Color(0xFF4D4D4D);

  static const Color text = Color(0xFFFFFFFF);

  /// Muted text. 4.5:1 or better on every dark surface. Do not go darker.
  static const Color muted = Color(0xFFA0A0A0);

  /// Placeholder text. Also passes 4.5:1. Do not go darker.
  static const Color placeholder = Color(0xFF8C8C8C);

  /// Body copy inside cards (`#d6d6d6` in the prototype).
  static const Color body = Color(0xFFD6D6D6);

  static const Color green = Color(0xFF2FCB5E);
  static const Color greenSoft = Color(0xFF123D22);
  static const Color greenInk = Color(0xFF7BE29A);

  /// Dark text that sits on a green fill.
  static const Color onGreen = Color(0xFF04210F);

  static const Color amber = Color(0xFFF2A24E);
  static const Color amberSoft = Color(0xFF2A1D0C);
  static const Color amberInk = Color(0xFFF5C58E);

  static const Color coral = Color(0xFFF0846C);
  static const Color coralSoft = Color(0xFF3A1F19);
  static const Color coralInk = Color(0xFFF5A08B);

  static const Color blue = Color(0xFF86B7F2);
  static const Color yellow = Color(0xFFF2C14E);

  /// The red snooker ball in the app icon.
  static const Color redBall = Color(0xFFB3261E);

  static const Color scrim = Color(0x9E000000);
}

/// Radii from the design tokens.
abstract final class AppRadii {
  static const double small = 12;
  static const double medium = 14;
  static const double large = 16;
  static const double sheet = 24;
}

/// Type scale from the design tokens: 12, 14, 16, 18, 22, 28.
abstract final class AppFontSizes {
  static const double caption = 12;
  static const double body = 14;
  static const double large = 16;
  static const double title = 18;
  static const double heading = 22;
  static const double display = 28;
}
