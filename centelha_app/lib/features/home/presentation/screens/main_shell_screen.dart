import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/member_status_utils.dart';
import '../../../../core/widgets/aurora_background.dart';
import '../../../../core/widgets/centelha_logo.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/rainbow_button.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../consultations/presentation/screens/consultations_screen.dart';
import '../../../member/presentation/providers/member_provider.dart';
import '../../../member/presentation/screens/guides_screen.dart';
import '../../../member/presentation/screens/profile_screen.dart';
import '../../../member/presentation/screens/spiritual_history_screen.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../scales/presentation/providers/scales_provider.dart';
import 'home_screen.dart';

class _NavDestination {
  const _NavDestination({
    required this.title,
    required this.shortLabel,
    required this.icon,
    required this.activeIcon,
    required this.accentColor,
    required this.screen,
  });

  final String title;
  final String shortLabel;
  final IconData icon;
  final IconData activeIcon;
  final Color accentColor;
  final Widget screen;
}

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final member = ref.watch(memberBundleProvider).valueOrNull;

    // Bloqueia sessões já salvas se o status do membro deixou de ser ATIVO/ESTAGIÁRIO
    if (member != null && !member.isStatusAllowed) {
      return Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Row(
            children: [
              CentelhaLogo(size: 32),
              SizedBox(width: 10),
              Text('A Centelha Divina'),
            ],
          ),
          actions: const [
            ThemeToggleButton(),
            SizedBox(width: 6),
          ],
        ),
        body: AuroraBackground(
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: GlassCard(
                    showRainbowTopBar: true,
                    accentColor: AppColors.danger,
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.lock_person_outlined,
                          color: AppColors.danger,
                          size: 46,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Acesso Restrito',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          MemberStatusUtils.deniedMessage(member.history.status),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: p.textSecondary,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 22),
                        RainbowButton(
                          label: 'Sair da Conta',
                          icon: Icons.logout_rounded,
                          onPressed: () => ref
                              .read(authControllerProvider.notifier)
                              .signOut(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final pushState = ref.watch(pushControllerProvider).valueOrNull;
    final pendingSwapsCount = ref.watch(pendingReceivedSwapsProvider).length;
    final showGuidesTab = member?.canAccessGuides ?? false;

    final destinations = <_NavDestination>[
      _NavDestination(
        title: 'A Centelha Divina',
        shortLabel: 'Início',
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        accentColor: AppColors.rainbowRed,
        screen: HomeScreen(
          onNavigateTab: (idx) {
            setState(() => _currentIndex = idx);
          },
        ),
      ),
      const _NavDestination(
        title: 'Histórico Espiritual',
        shortLabel: 'Espiritual',
        icon: Icons.auto_awesome_outlined,
        activeIcon: Icons.auto_awesome_rounded,
        accentColor: AppColors.rainbowLilac,
        screen: SpiritualHistoryScreen(),
      ),
      const _NavDestination(
        title: 'Minhas Consultas',
        shortLabel: 'Consultas',
        icon: Icons.forum_outlined,
        activeIcon: Icons.forum_rounded,
        accentColor: AppColors.rainbowBlue,
        screen: ConsultationsScreen(),
      ),
      if (showGuidesTab)
        const _NavDestination(
          title: 'Meus Guias',
          shortLabel: 'Guias',
          icon: Icons.stars_outlined,
          activeIcon: Icons.stars_rounded,
          accentColor: AppColors.rainbowGreen,
          screen: GuidesScreen(),
        ),
      const _NavDestination(
        title: 'Meu Perfil',
        shortLabel: 'Perfil',
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        accentColor: AppColors.rainbowYellow,
        screen: ProfileScreen(),
      ),
    ];

    final safeIndex = _currentIndex.clamp(0, destinations.length - 1);
    final active = destinations[safeIndex];

    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Row(
          children: [
            const CentelhaLogo(size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                active.title,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          const ThemeToggleButton(),
          IconButton(
            tooltip: 'Notificações',
            onPressed: () => context.push('/notifications'),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  pushState?.isEnabled == true
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: pushState?.isEnabled == true
                      ? p.readableAccent(AppColors.rainbowGreen)
                      : p.readableAccent(AppColors.rainbowBlue),
                  size: 22,
                ),
                if (pendingSwapsCount > 0)
                  Positioned(
                    right: -5,
                    top: -5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4.5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: AppColors.danger,
                      ),
                      child: Text(
                        '$pendingSwapsCount',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  )
                else if (pushState != null &&
                    !pushState.isEnabled &&
                    (pushState.supported || pushState.needsIosInstall))
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.rainbowCoral,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Advertências e Suspensões',
            onPressed: () => context.push('/warnings'),
            icon: Icon(
              Icons.warning_amber_rounded,
              color: p.readableAccent(AppColors.rainbowCoral),
              size: 22,
            ),
          ),
          IconButton(
            tooltip: 'Ajuda',
            onPressed: () => context.push('/help'),
            icon: Icon(
              Icons.help_outline_rounded,
              color: p.readableAccent(AppColors.rainbowYellow),
              size: 22,
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: AuroraBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: safeIndex,
            children: destinations.map((d) => d.screen).toList(),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              height: 70,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                color: p.navBarFill,
                border: Border.all(
                  color: p.glassBorderBright,
                  width: 1.1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: p.shadowColor,
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: List.generate(destinations.length, (i) {
                  final item = destinations[i];
                  final selected = i == safeIndex;
                  final accentReadable = p.readableAccent(item.accentColor);
                  return Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _currentIndex = i),
                      borderRadius: BorderRadius.circular(22),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: selected
                              ? item.accentColor.withValues(
                                  alpha: p.isDark ? 0.20 : 0.16,
                                )
                              : Colors.transparent,
                          border: selected
                              ? Border.all(
                                  color: item.accentColor.withValues(
                                    alpha: p.isDark ? 0.55 : 0.48,
                                  ),
                                )
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              selected ? item.activeIcon : item.icon,
                              size: 22,
                              color: selected ? accentReadable : p.textMuted,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.shortLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: selected ? p.textPrimary : p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
