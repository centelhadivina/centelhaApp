import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  // Base dark canvas (default dark mode)
  static const Color bgDeep = Color(0xFF070A14);
  static const Color bgMid = Color(0xFF0E1428);
  static const Color bgElevated = Color(0xFF161E38);

  // Base light canvas (clean white/pearl mode)
  static const Color lightBgDeep = Color(0xFFFFFFFF);
  static const Color lightBgMid = Color(0xFFF5F7FC);
  static const Color lightBgBottom = Color(0xFFEDF1FA);
  static const Color lightBgElevated = Color(0xFFFFFFFF);

  // Glass surfaces (dark defaults kept for static references)
  static const Color glassFill = Color(0x17FFFFFF);
  static const Color glassFillStrong = Color(0x24FFFFFF);
  static const Color glassBorder = Color(0x2EFFFFFF);
  static const Color glassBorderBright = Color(0x52FFFFFF);

  // Typography (dark defaults)
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFCBD5E1);
  static const Color textMuted = Color(0xFF94A3B8);

  // 7 Rainbow Rays (exact harmony with the 7-pointed Centelha star logo)
  static const Color rainbowRed = Color(0xFFFF3B4E);
  static const Color rainbowCoral = Color(0xFFFF8C24);
  static const Color rainbowYellow = Color(0xFFFFDF3B);
  static const Color rainbowGreen = Color(0xFF18C964);
  static const Color rainbowBlue = Color(0xFF00B4FF);
  static const Color rainbowIndigo = Color(0xFF2E7CF6);
  static const Color rainbowLilac = Color(0xFFA855F7);

  // Semantic accents
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFE11D48);
  static const Color whatsapp = Color(0xFF25D366);

  static const List<Color> rainbowList = [
    rainbowRed,
    rainbowCoral,
    rainbowYellow,
    rainbowGreen,
    rainbowBlue,
    rainbowIndigo,
    rainbowLilac,
  ];

  static const LinearGradient rainbowSpectrum = LinearGradient(
    colors: rainbowList,
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient rainbowPrimaryCta = LinearGradient(
    colors: [
      rainbowIndigo,
      rainbowBlue,
      rainbowGreen,
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient rainbowWarmAccent = LinearGradient(
    colors: [
      rainbowRed,
      rainbowCoral,
      rainbowYellow,
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient rainbowPrism = LinearGradient(
    colors: [
      rainbowRed,
      rainbowCoral,
      rainbowYellow,
      rainbowGreen,
      rainbowBlue,
      rainbowLilac,
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class AppPalette {
  const AppPalette({
    required this.isDark,
    required this.bgDeep,
    required this.bgMid,
    required this.bgBottom,
    required this.bgElevated,
    required this.glassFill,
    required this.glassTintTop,
    required this.glassTintBottom,
    required this.glassBorder,
    required this.glassBorderBright,
    required this.navBarFill,
    required this.inputFill,
    required this.inputFillDisabled,
    required this.chipFill,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.shadowColor,
    required this.orbOpacityScale,
  });

  final bool isDark;
  final Color bgDeep;
  final Color bgMid;
  final Color bgBottom;
  final Color bgElevated;
  final Color glassFill;
  final Color glassTintTop;
  final Color glassTintBottom;
  final Color glassBorder;
  final Color glassBorderBright;
  final Color navBarFill;
  final Color inputFill;
  final Color inputFillDisabled;
  final Color chipFill;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color shadowColor;
  final double orbOpacityScale;

  /// Garante contraste legível de cores vibrantes (como amarelo/ciano) no tema claro.
  Color readableAccent(Color color) {
    if (isDark) return color;
    if (color == AppColors.rainbowYellow) return const Color(0xFFB45309);
    if (color == AppColors.rainbowGreen) return const Color(0xFF047857);
    if (color == AppColors.rainbowBlue) return const Color(0xFF0369A1);
    if (color == AppColors.rainbowCoral) return const Color(0xFFC2410C);
    if (color == AppColors.rainbowRed) return const Color(0xFFBE123C);
    if (color == AppColors.rainbowIndigo) return const Color(0xFF1D4ED8);
    if (color == AppColors.rainbowLilac) return const Color(0xFF7E22CE);
    final hsl = HSLColor.fromColor(color);
    if (hsl.lightness > 0.45) {
      return hsl.withLightness(0.36).toColor();
    }
    return color;
  }

  static const AppPalette dark = AppPalette(
    isDark: true,
    bgDeep: AppColors.bgDeep,
    bgMid: AppColors.bgMid,
    bgBottom: Color(0xFF0A0F1F),
    bgElevated: AppColors.bgElevated,
    glassFill: Color(0x17FFFFFF),
    glassTintTop: Color(0x1FFFFFFF),
    glassTintBottom: Color(0x0AFFFFFF),
    glassBorder: Color(0x2EFFFFFF),
    glassBorderBright: Color(0x52FFFFFF),
    navBarFill: Color(0xBF161E38),
    inputFill: Color(0x12FFFFFF),
    inputFillDisabled: Color(0x08FFFFFF),
    chipFill: Color(0x14FFFFFF),
    divider: Color(0x17FFFFFF),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFFCBD5E1),
    textMuted: Color(0xFF94A3B8),
    shadowColor: Color(0x47000000),
    orbOpacityScale: 1.0,
  );

  static const AppPalette light = AppPalette(
    isDark: false,
    bgDeep: AppColors.lightBgDeep,
    bgMid: AppColors.lightBgMid,
    bgBottom: AppColors.lightBgBottom,
    bgElevated: AppColors.lightBgElevated,
    glassFill: Color(0xBDFFFFFF),
    glassTintTop: Color(0xE0FFFFFF),
    glassTintBottom: Color(0x9EFFFFFF),
    glassBorder: Color(0x1F0F172A),
    glassBorderBright: Color(0x2E0F172A),
    navBarFill: Color(0xD9FFFFFF),
    inputFill: Color(0xD6FFFFFF),
    inputFillDisabled: Color(0x0D0F172A),
    chipFill: Color(0x100F172A),
    divider: Color(0x170F172A),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF334155),
    textMuted: Color(0xFF64748B),
    shadowColor: Color(0x1A0F172A),
    orbOpacityScale: 0.72,
  );
}

extension AppPaletteContext on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  AppPalette get palette => isDark ? AppPalette.dark : AppPalette.light;
}
