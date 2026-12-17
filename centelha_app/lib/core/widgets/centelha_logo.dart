import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class CentelhaLogo extends StatelessWidget {
  const CentelhaLogo({
    super.key,
    this.size = 96,
    this.showHalo = false,
  });

  static const String assetPath = 'assets/images/centelha_new.png';

  final double size;
  final bool showHalo;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    final image = Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );

    if (!showHalo) return image;

    return Container(
      width: size + 26,
      height: size + 26,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: p.isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.90),
        border: Border.all(
          color: p.glassBorderBright,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.rainbowBlue.withValues(
              alpha: p.isDark ? 0.28 : 0.16,
            ),
            blurRadius: 28,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: AppColors.rainbowLilac.withValues(
              alpha: p.isDark ? 0.22 : 0.12,
            ),
            blurRadius: 34,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Center(child: image),
    );
  }
}
