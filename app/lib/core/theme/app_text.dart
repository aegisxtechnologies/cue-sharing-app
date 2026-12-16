import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// Text styles from the prototype. Sizes: 12, 14, 16, 18, 22, 28. Font: Inter.
abstract final class AppText {
  static const String family = 'Inter';

  static const TextStyle base = TextStyle(
    fontFamily: family,
    fontSize: AppFontSizes.body,
    height: 1.4,
    color: AppColors.text,
    fontWeight: FontWeight.w400,
  );

  /// Muted 12 px caption, used for the second line of a row.
  static const TextStyle caption = TextStyle(
    fontFamily: family,
    fontSize: AppFontSizes.caption,
    height: 1.4,
    color: AppColors.muted,
  );

  /// Muted 14 px text.
  static const TextStyle bodyMuted = TextStyle(
    fontFamily: family,
    fontSize: AppFontSizes.body,
    height: 1.4,
    color: AppColors.muted,
  );

  static const TextStyle body = base;

  /// 14 px, bold. The bold line at the top of an alert card.
  static const TextStyle bodyStrong = TextStyle(
    fontFamily: family,
    fontSize: AppFontSizes.body,
    height: 1.4,
    color: AppColors.text,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle large = TextStyle(
    fontFamily: family,
    fontSize: AppFontSizes.large,
    height: 1.4,
    color: AppColors.text,
  );

  /// 16 px, bold. Names and titles inside rows and cards.
  static const TextStyle largeStrong = TextStyle(
    fontFamily: family,
    fontSize: AppFontSizes.large,
    height: 1.4,
    color: AppColors.text,
    fontWeight: FontWeight.w700,
  );

  /// 16 px, semi-bold. Section titles.
  static const TextStyle largeSemi = TextStyle(
    fontFamily: family,
    fontSize: AppFontSizes.large,
    height: 1.4,
    color: AppColors.text,
    fontWeight: FontWeight.w600,
  );

  /// 18 px, semi-bold.
  static const TextStyle title = TextStyle(
    fontFamily: family,
    fontSize: AppFontSizes.title,
    height: 1.4,
    color: AppColors.text,
    fontWeight: FontWeight.w600,
  );

  /// 22 px, bold. Tab screen titles.
  static const TextStyle heading = TextStyle(
    fontFamily: family,
    fontSize: AppFontSizes.heading,
    height: 1.1,
    letterSpacing: -0.22,
    color: AppColors.text,
    fontWeight: FontWeight.w700,
  );

  /// 28 px, bold. Welcome headline.
  static const TextStyle display = TextStyle(
    fontFamily: family,
    fontSize: AppFontSizes.display,
    height: 1.1,
    letterSpacing: -0.28,
    color: AppColors.text,
    fontWeight: FontWeight.w700,
  );

  /// Scores and ratings use tabular figures so digits do not jump.
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  /// A big tabular number. [size] is 44 for scores.
  static TextStyle number(double size, {Color color = AppColors.text}) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      height: 1,
      letterSpacing: -size * 0.02,
      color: color,
      fontWeight: FontWeight.w700,
      fontFeatures: tabular,
    );
  }
}
