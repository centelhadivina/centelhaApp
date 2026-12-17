import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_colors.dart';
import '../theme/theme_provider.dart';

class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key, this.framed = false});

  final bool framed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final isDark = mode == ThemeMode.dark;
    final p = context.palette;

    final icon = AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      transitionBuilder: (child, anim) => RotationTransition(
        turns: Tween<double>(begin: 0.75, end: 1.0).animate(anim),
        child: FadeTransition(opacity: anim, child: child),
      ),
      child: Icon(
        isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
        key: ValueKey(isDark),
        size: 21,
        color: isDark
            ? AppColors.rainbowYellow
            : p.readableAccent(AppColors.rainbowIndigo),
      ),
    );

    return IconButton(
      tooltip: isDark ? 'Mudar para tema claro' : 'Mudar para tema escuro',
      onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
      style: framed
          ? IconButton.styleFrom(
              backgroundColor: p.glassFill,
              side: BorderSide(color: p.glassBorder),
            )
          : null,
      icon: icon,
    );
  }
}
