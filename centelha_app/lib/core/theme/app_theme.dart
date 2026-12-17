import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData get darkTheme {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData.dark().textTheme,
    ).apply(
      bodyColor: AppPalette.dark.textPrimary,
      displayColor: AppPalette.dark.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppPalette.dark.bgDeep,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.rainbowBlue,
        secondary: AppColors.rainbowLilac,
        tertiary: AppColors.rainbowGreen,
        surface: AppColors.bgMid,
        error: AppColors.danger,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.textPrimary,
      ),
      textTheme: baseTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: AppPalette.dark.textPrimary,
        ),
        iconTheme: IconThemeData(color: AppPalette.dark.textPrimary),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppPalette.dark.bgElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: AppPalette.dark.glassBorder),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppPalette.dark.bgElevated,
        contentTextStyle: baseTextTheme.bodyMedium?.copyWith(
          color: AppPalette.dark.textPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppPalette.dark.glassBorder),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dividerColor: AppPalette.dark.divider,
    );
  }

  static ThemeData get lightTheme {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData.light().textTheme,
    ).apply(
      bodyColor: AppPalette.light.textPrimary,
      displayColor: AppPalette.light.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppPalette.light.bgDeep,
      colorScheme: const ColorScheme.light(
        primary: AppColors.rainbowIndigo,
        secondary: AppColors.rainbowLilac,
        tertiary: AppColors.rainbowGreen,
        surface: AppColors.lightBgMid,
        error: AppColors.danger,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Color(0xFF0F172A),
      ),
      textTheme: baseTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: AppPalette.light.textPrimary,
        ),
        iconTheme: IconThemeData(color: AppPalette.light.textPrimary),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppPalette.light.bgElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: AppPalette.light.glassBorder),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF0F172A),
        contentTextStyle: baseTextTheme.bodyMedium?.copyWith(
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dividerColor: AppPalette.light.divider,
    );
  }
}
