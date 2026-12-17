import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Fundo adaptável (escuro luminoso ou claro branco perolado) com auras sutis
/// nas 7 cores do arco-íris por trás dos cartões em vidro fosco.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({
    super.key,
    required this.child,
    this.showTopSpectrumLine = true,
  });

  final Widget child;
  final bool showTopSpectrumLine;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = p.orbOpacityScale;

    return Stack(
      children: [
        // Base gradient (dark cosmic or luminous white)
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                p.bgDeep,
                p.bgMid,
                p.bgBottom,
              ],
            ),
          ),
        ),
        // Top-left warm ray (Red + Coral + Yellow)
        Positioned(
          top: -110,
          left: -90,
          child: _AuroraOrb(
            size: 320,
            colors: [
              AppColors.rainbowRed.withValues(alpha: 0.24 * s),
              AppColors.rainbowCoral.withValues(alpha: 0.14 * s),
              AppColors.rainbowYellow.withValues(alpha: 0.05 * s),
              Colors.transparent,
            ],
          ),
        ),
        // Top-right cool ray (Indigo + Lilac)
        Positioned(
          top: 40,
          right: -120,
          child: _AuroraOrb(
            size: 340,
            colors: [
              AppColors.rainbowLilac.withValues(alpha: 0.22 * s),
              AppColors.rainbowIndigo.withValues(alpha: 0.14 * s),
              Colors.transparent,
            ],
          ),
        ),
        // Mid-left green/teal ray
        Positioned(
          top: 320,
          left: -130,
          child: _AuroraOrb(
            size: 310,
            colors: [
              AppColors.rainbowGreen.withValues(alpha: 0.18 * s),
              AppColors.rainbowBlue.withValues(alpha: 0.08 * s),
              Colors.transparent,
            ],
          ),
        ),
        // Bottom-right blue/yellow prism glow
        Positioned(
          bottom: -120,
          right: -80,
          child: _AuroraOrb(
            size: 340,
            colors: [
              AppColors.rainbowBlue.withValues(alpha: 0.20 * s),
              AppColors.rainbowGreen.withValues(alpha: 0.10 * s),
              Colors.transparent,
            ],
          ),
        ),
        // Bottom-left subtle warm gold glow
        Positioned(
          bottom: -90,
          left: -60,
          child: _AuroraOrb(
            size: 260,
            colors: [
              AppColors.rainbowYellow.withValues(alpha: 0.16 * s),
              AppColors.rainbowCoral.withValues(alpha: 0.07 * s),
              Colors.transparent,
            ],
          ),
        ),
        if (showTopSpectrumLine)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: SizedBox(
                height: 3,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppColors.rainbowSpectrum,
                  ),
                ),
              ),
            ),
          ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _AuroraOrb extends StatelessWidget {
  const _AuroraOrb({
    required this.size,
    required this.colors,
  });

  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: colors),
        ),
      ),
    );
  }
}
