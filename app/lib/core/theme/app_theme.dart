import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text.dart';

/// The one dark Material 3 theme. Same look on Android and iPhone.
ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.green,
    onPrimary: AppColors.onGreen,
    secondary: AppColors.green,
    onSecondary: AppColors.onGreen,
    error: AppColors.coral,
    onError: AppColors.bg,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.line2,
    outlineVariant: AppColors.line,
    surfaceContainerHighest: AppColors.surface2,
    secondaryContainer: AppColors.greenSoft,
    onSecondaryContainer: AppColors.green,
  );

  const textTheme = TextTheme(
    bodySmall: AppText.caption,
    bodyMedium: AppText.body,
    bodyLarge: AppText.large,
    titleMedium: AppText.largeStrong,
    titleLarge: AppText.title,
    headlineSmall: AppText.heading,
    headlineMedium: AppText.display,
    labelLarge: AppText.largeStrong,
    labelMedium: AppText.caption,
    labelSmall: AppText.caption,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    canvasColor: AppColors.bg,
    fontFamily: AppText.family,
    textTheme: textTheme,
    splashFactory: InkRipple.splashFactory,
    dividerColor: AppColors.line,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.greenSoft,
      indicatorShape: const StadiumBorder(),
      elevation: 0,
      height: 76,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: selected ? AppColors.green : AppColors.muted,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return AppText.caption.copyWith(
          color: selected ? AppColors.text : AppColors.muted,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        );
      }),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: AppColors.scrim,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.sheet),
        ),
        side: BorderSide(color: AppColors.line2),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Colors.white,
      contentTextStyle: AppText.largeStrong.copyWith(
        color: AppColors.bg,
        fontSize: AppFontSizes.body,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.small),
      ),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.green,
      selectionColor: AppColors.greenSoft,
      selectionHandleColor: AppColors.green,
    ),
  );
}
