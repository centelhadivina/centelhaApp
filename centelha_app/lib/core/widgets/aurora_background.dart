import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Fundo escuro luminoso com auras sutis nas 7 cores do arco-íris,
/// criando profundidade para os cartões de vidro fosco (glassmorphism).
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
    return Stack(
      children: [
        // Base deep gradient
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.bgDeep,
                AppColors.bgMid,
                Color(0xFF0A0F1F),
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
              AppColors.rainbowRed.withValues(alpha: 0.24),
              AppColors.rainbowCoral.withValues(alpha: 0.14),
              AppColors.rainbowYellow.withValues(alpha: 0.04),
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
              AppColors.rainbowLilac.withValues(alpha: 0.22),
              AppColors.rainbowIndigo.withValues(alpha: 0.14),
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
              AppColors.rainbowGreen.withValues(alpha: 0.18),
              AppColors.rainbowBlue.withValues(alpha: 0.08),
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
              AppColors.rainbowBlue.withValues(alpha: 0.22),
              AppColors.rainbowGreen.withValues(alpha: 0.10),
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
              AppColors.rainbowYellow.withValues(alpha: 0.14),
              AppColors.rainbowCoral.withValues(alpha: 0.06),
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
          gradient: RadialGradient(
            colors: colors,
          ),
        ),
      ),
    );
  }
}
