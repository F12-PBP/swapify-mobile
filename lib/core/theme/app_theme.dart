import 'package:flutter/material.dart';

import '../motion/app_motion.dart';

abstract final class SwapifyColors {
  static const primary = Color(0xFF73141D);
  static const primaryLight = Color(0xFFFBF4F5);
  static const secondary = Color(0xFF9E9766);
  static const background = Color(0xFFF8F7F4);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFEDE8E8);
  static const muted = Color(0xFF786567);
  static const text = Color(0xFF2B2525);

  // Further shades from the Figma palette.
  static const primarySoft = Color(0xFFF2C6C9);
  static const primaryDark = Color(0xFF5D1116);
  static const primaryDeep = Color(0xFF370B0E);
  static const neutral20 = Color(0xFFFBFAFA);
  static const neutral30 = Color(0xFFF6F4F4);
  static const neutral50 = Color(0xFFD8D1D1);
  static const neutral60 = Color(0xFFB7ABAB);
  static const neutral70 = Color(0xFF988385);
  static const neutral90 = Color(0xFF5C4E4F);
  static const neutral100 = Color(0xFF423838);
  static const neutral120 = Color(0xFF191717);
  static const primary20 = Color(0xFFF9E6E6);
  static const yellow30 = Color(0xFFF4CE87);
  static const secondary70 = Color(0xFF6E6841);

  // Status colors: text on its matching soft background.
  static const pending = Color(0xFF534D31);
  static const pendingSoft = Color(0xFFEFEEE6);
  static const success = Color(0xFF227D51);
  static const successSoft = Color(0xFFF0F7F3);
  static const warning = Color(0xFFBF7F00);
  static const warningSoft = Color(0xFFFDF6EA);
  static const danger = Color(0xFFAD2719);
  static const dangerSoft = Color(0xFFFEEEED);
}

abstract final class AppTheme {
  static ThemeData get light {
    const colorScheme = ColorScheme.light(
      primary: SwapifyColors.primary,
      onPrimary: SwapifyColors.surface,
      primaryContainer: SwapifyColors.primaryLight,
      onPrimaryContainer: SwapifyColors.primary,
      secondary: SwapifyColors.secondary,
      surface: SwapifyColors.surface,
      onSurface: SwapifyColors.text,
    );
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = base.textTheme.apply(
      fontFamily: 'PlusJakartaSans',
      bodyColor: SwapifyColors.text,
      displayColor: SwapifyColors.text,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: SwapifyColors.background,
      fontFamily: 'PlusJakartaSans',
      textTheme: textTheme.copyWith(
        headlineSmall: textTheme.headlineSmall?.copyWith(
          fontFamily: 'Fraunces',
          fontWeight: FontWeight.w600,
          fontSize: 24,
          height: 32 / 24,
        ),
        titleLarge: textTheme.titleLarge?.copyWith(
          fontFamily: 'Fraunces',
          fontSize: 20,
          height: 28 / 20,
        ),
        bodyMedium: textTheme.bodyMedium?.copyWith(
          fontSize: 14,
          height: 20 / 14,
          color: SwapifyColors.muted,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: MotionAwareCupertinoTransitionsBuilder(),
          TargetPlatform.macOS: SoftPageTransitionsBuilder(),
          TargetPlatform.linux: SoftPageTransitionsBuilder(),
          TargetPlatform.windows: SoftPageTransitionsBuilder(),
          TargetPlatform.fuchsia: SoftPageTransitionsBuilder(),
        },
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: SwapifyColors.primary,
        contentTextStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 13,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 6,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: SwapifyColors.surface,
        indicatorColor: SwapifyColors.primaryLight,
        surfaceTintColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? SwapifyColors.primary
                : SwapifyColors.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? SwapifyColors.primary
                : SwapifyColors.muted,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SwapifyColors.primary,
          side: const BorderSide(color: SwapifyColors.primary, width: 1.6),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
