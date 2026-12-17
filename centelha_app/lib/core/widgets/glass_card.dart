import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.borderRadius = 22,
    this.blurSigma = 16,
    this.accentColor,
    this.showRainbowTopBar = false,
    this.onTap,
    this.fillColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final double blurSigma;
  final Color? accentColor;
  final bool showRainbowTopBar;
  final VoidCallback? onTap;
  final Color? fillColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = BorderRadius.circular(borderRadius);
    final borderColor = accentColor != null
        ? accentColor!.withValues(alpha: p.isDark ? 0.42 : 0.34)
        : p.glassBorder;

    Widget content = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            color: fillColor ?? p.glassFill,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: p.isDark
                  ? [
                      (accentColor ?? Colors.white).withValues(
                        alpha: accentColor != null ? 0.14 : 0.12,
                      ),
                      Colors.white.withValues(alpha: 0.04),
                    ]
                  : [
                      accentColor != null
                          ? Color.alphaBlend(
                              accentColor!.withValues(alpha: 0.07),
                              p.glassTintTop,
                            )
                          : p.glassTintTop,
                      p.glassTintBottom,
                    ],
            ),
            border: Border.all(color: borderColor, width: 1.1),
            boxShadow: [
              BoxShadow(
                color: accentColor != null && p.isDark
                    ? accentColor!.withValues(alpha: 0.12)
                    : p.shadowColor,
                blurRadius: p.isDark ? 24 : 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showRainbowTopBar)
                Container(
                  height: 3,
                  decoration: const BoxDecoration(
                    gradient: AppColors.rainbowSpectrum,
                  ),
                ),
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      ),
    );

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          splashColor: (accentColor ?? AppColors.rainbowBlue).withValues(
            alpha: 0.16,
          ),
          highlightColor: (p.isDark ? Colors.white : Colors.black).withValues(
            alpha: 0.04,
          ),
          child: content,
        ),
      );
    }

    if (margin != null) {
      content = Padding(padding: margin!, child: content);
    }
    return content;
  }
}
