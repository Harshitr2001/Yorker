import 'package:flutter/material.dart';

/// Colours taken from the Yorker logo: charcoal ink with a mint accent.
abstract final class AppColors {
  static const ink = Color(0xFF1A2030);
  static const inkSoft = Color(0xFF2B3347);
  static const mint = Color(0xFF45E3A3);
  static const mintSoft = Color(0xFFE2FAF0);

  /// Mint dark enough to be read as text on white.
  static const green = Color(0xFF0A7551);
  static const background = Color(0xFFF3F5F8);
  static const border = Color(0xFFE0E5EC);
  static const muted = Color(0xFF5B6577);
  static const onInkMuted = Color(0xFFB4BDCE);
  static const danger = Color(0xFFC62F3B);
  static const gold = Color(0xFFF2C14E);
}

abstract final class AppTheme {
  static final _radius = BorderRadius.circular(12);

  static ThemeData get light {
    final colors = ColorScheme.fromSeed(seedColor: AppColors.mint).copyWith(
      primary: AppColors.ink,
      onPrimary: Colors.white,
      secondary: AppColors.mint,
      onSecondary: AppColors.ink,
      surface: Colors.white,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
      outline: AppColors.border,
      error: AppColors.danger,
    );

    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: _radius,
          borderSide: BorderSide(color: color, width: width),
        );

    final buttonShape = RoundedRectangleBorder(borderRadius: _radius);
    const buttonText = TextStyle(
        fontFamily: 'Poppins', fontSize: 14, fontWeight: FontWeight.w600);

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Poppins',
      colorScheme: colors,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.ink,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        enabledBorder: inputBorder(AppColors.border),
        disabledBorder: inputBorder(AppColors.border),
        focusedBorder: inputBorder(AppColors.ink, 2),
        errorBorder: inputBorder(AppColors.danger),
        focusedErrorBorder: inputBorder(AppColors.danger, 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.mint,
          foregroundColor: AppColors.ink,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.muted,
          minimumSize: const Size(64, 48),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: const Size(64, 48),
          side: const BorderSide(color: AppColors.border),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.mint,
        foregroundColor: AppColors.ink,
        extendedTextStyle: buttonText,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.inkSoft,
        contentTextStyle: TextStyle(fontFamily: 'Poppins', color: Colors.white),
      ),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: AppColors.green),
    );
  }
}
