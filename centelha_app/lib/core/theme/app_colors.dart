import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  // Base canvas (deep luminous night for refined glassmorphism)
  static const Color bgDeep = Color(0xFF070A14);
  static const Color bgMid = Color(0xFF0E1428);
  static const Color bgElevated = Color(0xFF161E38);

  // Glass surfaces
  static const Color glassFill = Color(0x17FFFFFF);
  static const Color glassFillStrong = Color(0x24FFFFFF);
  static const Color glassBorder = Color(0x2EFFFFFF);
  static const Color glassBorderBright = Color(0x52FFFFFF);

  // Typography
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFCBD5E1);
  static const Color textMuted = Color(0xFF94A3B8);

  // 7 Rainbow Rays (Graus da Centelha)
  static const Color rainbowRed = Color(0xFFFF4D6D);
  static const Color rainbowCoral = Color(0xFFFF8A5B);
  static const Color rainbowYellow = Color(0xFFFFD166);
  static const Color rainbowGreen = Color(0xFF2EC4B6);
  static const Color rainbowBlue = Color(0xFF3A86FF);
  static const Color rainbowIndigo = Color(0xFF6C63FF);
  static const Color rainbowLilac = Color(0xFFC77DFF);

  // Semantic accents
  static const Color success = Color(0xFF34D399);
  static const Color warning = Color(0xFFFBBF24);
  static const Color danger = Color(0xFFFB7185);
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
