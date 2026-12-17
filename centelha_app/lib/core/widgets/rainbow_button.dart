import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class RainbowButton extends StatelessWidget {
  const RainbowButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.gradient,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final Gradient? gradient;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isDisabled = onPressed == null || isLoading;
    return Opacity(
      opacity: isDisabled ? 0.6 : 1,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: gradient ??
              const LinearGradient(
                colors: [
                  AppColors.rainbowRed,
                  AppColors.rainbowCoral,
                  AppColors.rainbowIndigo,
                  AppColors.rainbowBlue,
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
          boxShadow: [
            BoxShadow(
              color: AppColors.rainbowIndigo.withValues(alpha: 0.30),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isDisabled ? null : onPressed,
            borderRadius: BorderRadius.circular(18),
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: Colors.white, size: 20),
                          const SizedBox(width: 9),
                        ],
                        Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlassOutlineButton extends StatelessWidget {
  const GlassOutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.accentColor,
    this.height = 50,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? accentColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = accentColor != null
        ? p.readableAccent(accentColor!)
        : p.textPrimary;

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: p.isDark
            ? Colors.white.withValues(alpha: 0.06)
            : (accentColor ?? p.textPrimary).withValues(alpha: 0.07),
        border: Border.all(
          color: (accentColor ?? p.textPrimary).withValues(
            alpha: p.isDark ? 0.34 : 0.38,
          ),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: color, size: 19),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
