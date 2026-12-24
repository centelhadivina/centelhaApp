import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/ribbon_badge.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../member/presentation/providers/member_provider.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../scales/presentation/providers/scales_provider.dart';
import '../../../warnings/presentation/providers/warnings_provider.dart';
import '../../domain/entities/home_feed.dart';
import '../providers/home_provider.dart';

enum _EventFilter { proximos, festas, todos }

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    required this.onNavigateTab,
  });

  final ValueChanged<int> onNavigateTab;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  _EventFilter _filter = _EventFilter.proximos;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final memberAsync = ref.watch(memberBundleProvider);
    final feedAsync = ref.watch(homeFeedProvider);
    final warningsAsync = ref.watch(warningsSummaryProvider);
    final pendingSwaps = ref.watch(pendingReceivedSwapsProvider);
    final pushAsync = ref.watch(pushControllerProvider);
    final pushState = pushAsync.valueOrNull;
    final bannerDismissed = ref.watch(pushBannerDismissedProvider);

    final showPushPrompt = !bannerDismissed &&
        pushState != null &&
        !pushState.isEnabled &&
        !pushState.isBlocked &&
        (pushState.supported || pushState.needsIosInstall);

    final member = memberAsync.valueOrNull;
    final firstName = (member?.profile.nome ?? 'Médium')
        .trim()
        .split(RegExp(r'\s+'))
        .first;

    return RefreshIndicator(
      color: AppColors.rainbowBlue,
      backgroundColor: p.bgElevated,
      onRefresh: () async {
        ref.invalidate(memberBundleProvider);
        ref.invalidate(warningsSummaryProvider);
        ref.invalidate(mySwapRequestsProvider);
        final _ = await ref.refresh(homeFeedProvider.future);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
        children: [
          // Greeting Header Card
          GlassCard(
            showRainbowTopBar: true,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      padding: const EdgeInsets.all(2.5),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.rainbowPrism,
                      ),
                      child: ClipOval(
                        child: Container(
                          color: p.bgMid,
                          child: (member?.profile.photoUrl ?? '').isNotEmpty
                              ? Image.network(
                                  member!.profile.photoUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      _InitialAvatar(name: firstName),
                                )
                              : _InitialAvatar(name: firstName),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Axé, $firstName!',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            member != null && member.profile.numeroCadastro.isNotEmpty
                                ? 'Cadastro #${member.profile.numeroCadastro}${member.profile.nucleo != null ? ' • ${member.profile.nucleo}' : ''}'
                                : 'A Centelha Divina',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Ajuda',
                      onPressed: () => context.push('/help'),
                      style: IconButton.styleFrom(
                        backgroundColor: p.chipFill,
                        side: BorderSide(color: p.glassBorder),
                      ),
                      icon: Icon(
                        Icons.help_outline_rounded,
                        color: p.readableAccent(AppColors.rainbowYellow),
                        size: 20,
                      ),
                    ),
                  ],
                ),
                if (member != null) ...[
                  const SizedBox(height: 12),
                  RibbonBadge(
                    classification: member.history.grauFita,
                    compact: true,
                  ),
                ],
              ],
            ),
          ),

          // Prompt amigável para ativar notificações Push no PWA (Android, iOS e Desktop)
          if (showPushPrompt) ...[
            const SizedBox(height: 14),
            GlassCard(
              onTap: () => context.push('/notifications'),
              accentColor: pushState.needsIosInstall
                  ? AppColors.rainbowYellow
                  : AppColors.rainbowBlue,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (pushState.needsIosInstall
                              ? AppColors.rainbowYellow
                              : AppColors.rainbowBlue)
                          .withValues(alpha: p.isDark ? 0.18 : 0.14),
                    ),
                    child: Icon(
                      pushState.needsIosInstall
                          ? Icons.ios_share_rounded
                          : Icons.notifications_active_outlined,
                      size: 20,
                      color: p.readableAccent(
                        pushState.needsIosInstall
                            ? AppColors.rainbowYellow
                            : AppColors.rainbowBlue,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pushState.needsIosInstall
                              ? 'Receba avisos no iPhone / iPad'
                              : 'Ative as notificações da Casa',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          pushState.needsIosInstall
                              ? 'Toque aqui para ver como adicionar à Tela de Início e liberar push.'
                              : 'Receba avisos de festas, cursos e comunicados mesmo com o app fechado.',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textSecondary,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Dispensar',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => ref
                        .read(pushBannerDismissedProvider.notifier)
                        .dismiss(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: p.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Dynamic alert if user has pending scale swap requests to respond
          if (pendingSwaps.isNotEmpty) ...[
            const SizedBox(height: 14),
            GlassCard(
              onTap: () => context.push('/escalas/status'),
              accentColor: AppColors.rainbowCoral,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Icon(
                    Icons.swap_horiz_rounded,
                    color: p.readableAccent(AppColors.rainbowCoral),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Você tem ${pendingSwaps.length} solicitação(ões) de troca de escala aguardando resposta. Toque para aceitar ou rejeitar.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: p.textMuted,
                  ),
                ],
              ),
            ),
          ],

          // Dynamic alert if user has active suspension/warnings
          if (warningsAsync.valueOrNull != null &&
              !warningsAsync.valueOrNull!.isEmpty) ...[
            const SizedBox(height: 14),
            GlassCard(
              onTap: () => context.push('/warnings'),
              accentColor: warningsAsync.valueOrNull!.emSuspensao
                  ? AppColors.danger
                  : AppColors.rainbowCoral,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: warningsAsync.valueOrNull!.emSuspensao
                        ? AppColors.danger
                        : p.readableAccent(AppColors.rainbowCoral),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      warningsAsync.valueOrNull!.emSuspensao
                          ? 'Você possui uma suspensão registrada. Toque para ver detalhes.'
                          : 'Você possui ${warningsAsync.valueOrNull!.warnings.length} advertência(s) registrada(s). Toque para consultar.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: p.textMuted,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),

          // Quick Access Grid
          Row(
            children: [
              Expanded(
                child: _QuickShortcut(
                  icon: Icons.auto_awesome_rounded,
                  label: 'Histórico\nEspiritual',
                  color: AppColors.rainbowLilac,
                  onTap: () => widget.onNavigateTab(1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickShortcut(
                  icon: Icons.forum_outlined,
                  label: 'Minhas\nConsultas',
                  color: AppColors.rainbowBlue,
                  onTap: () => widget.onNavigateTab(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickShortcut(
                  icon: Icons.warning_amber_rounded,
                  label: 'Advertências\ne Susp.',
                  color: AppColors.rainbowCoral,
                  onTap: () => context.push('/warnings'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickShortcut(
                  icon: Icons.support_agent_rounded,
                  label: 'Ajuda &\nWhatsApp',
                  color: AppColors.rainbowGreen,
                  onTap: () => context.push('/help'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Escalas Menus (Minhas Escalas, Escalas Gerais, Solicitar Troca)
          const SectionHeader(
            title: 'Escalas',
            subtitle: 'Minhas escalas, escala geral e troca de escala',
            accentColor: AppColors.rainbowIndigo,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickShortcut(
                  icon: Icons.event_note_rounded,
                  label: 'Minhas\nEscalas',
                  color: AppColors.rainbowBlue,
                  onTap: () => context.push('/escalas?tab=0'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickShortcut(
                  icon: Icons.groups_rounded,
                  label: 'Escalas\nGerais',
                  color: AppColors.rainbowLilac,
                  onTap: () => context.push('/escalas/gerais'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickShortcut(
                  icon: Icons.swap_horiz_rounded,
                  label: 'Trocar\nEscala',
                  color: AppColors.rainbowCoral,
                  onTap: () => context.push('/escalas/troca'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Avisos Section
          const SectionHeader(
            title: 'Avisos da Casa',
            subtitle: 'Comunicados e destaques importantes',
            accentColor: AppColors.rainbowYellow,
          ),
          const SizedBox(height: 12),
          feedAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.rainbowIndigo),
              ),
            ),
            error: (err, _) => EmptyStateWidget(
              icon: Icons.cloud_off_rounded,
              title: 'Erro ao carregar avisos e agenda',
              message: err.toString().replaceFirst('Exception: ', ''),
              accentColor: AppColors.danger,
              actionLabel: 'Recarregar',
              onAction: () => ref.invalidate(homeFeedProvider),
            ),
            data: (feed) {
              final filteredEvents = _applyFilter(feed.events);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 152,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: feed.notices.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (ctx, i) {
                        final n = feed.notices[i];
                        final accentText = p.readableAccent(n.accentColor);
                        return SizedBox(
                          width: 278,
                          child: GlassCard(
                            accentColor: n.accentColor,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(999),
                                        color: n.accentColor.withValues(
                                          alpha: p.isDark ? 0.18 : 0.14,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            n.icon,
                                            size: 13,
                                            color: accentText,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            n.tag,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: accentText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Spacer(),
                                    if (n.dateLabel != null)
                                      Text(
                                        n.dateLabel!,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: p.textMuted,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  n.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Expanded(
                                  child: Text(
                                    n.message,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: p.textSecondary,
                                      height: 1.38,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Upcoming Parties & Events
                  const SectionHeader(
                    title: 'Próximas Festas e Eventos',
                    subtitle: 'Calendário oficial sincronizado do Supabase',
                    accentColor: AppColors.rainbowRed,
                  ),
                  const SizedBox(height: 12),

                  // Filter Chips
                  Row(
                    children: [
                      _FilterPill(
                        label: 'Próximos',
                        selected: _filter == _EventFilter.proximos,
                        color: AppColors.rainbowBlue,
                        onTap: () =>
                            setState(() => _filter = _EventFilter.proximos),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'Festas',
                        selected: _filter == _EventFilter.festas,
                        color: AppColors.rainbowYellow,
                        onTap: () =>
                            setState(() => _filter = _EventFilter.festas),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'Calendário Completo',
                        selected: _filter == _EventFilter.todos,
                        color: AppColors.rainbowLilac,
                        onTap: () =>
                            setState(() => _filter = _EventFilter.todos),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (filteredEvents.isEmpty)
                    const EmptyStateWidget(
                      icon: Icons.event_outlined,
                      title: 'Nenhum evento neste filtro',
                      message:
                          'Tente selecionar "Calendário Completo" para visualizar todas as datas registradas.',
                      accentColor: AppColors.rainbowBlue,
                    )
                  else
                    ...filteredEvents.take(25).toList().asMap().entries.map(
                      (entry) {
                        final idx = entry.key;
                        final event = entry.value;
                        final color = event.isFesta
                            ? AppColors.rainbowYellow
                            : AppColors.rainbowList[
                                idx % AppColors.rainbowList.length];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _EventCard(event: event, accent: color),
                        );
                      },
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  List<CalendarEvent> _applyFilter(List<CalendarEvent> all) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (_filter) {
      case _EventFilter.festas:
        final upcomingFestas =
            all.where((e) => e.isFesta && !e.date.isBefore(today)).toList();
        return upcomingFestas.isNotEmpty
            ? upcomingFestas
            : all.where((e) => e.isFesta).toList();
      case _EventFilter.proximos:
        final upcoming = all.where((e) => !e.date.isBefore(today)).toList();
        return upcoming.isNotEmpty ? upcoming : all;
      case _EventFilter.todos:
        return all;
    }
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        name.isEmpty ? 'C' : name[0].toUpperCase(),
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: context.palette.textPrimary,
        ),
      ),
    );
  }
}

class _QuickShortcut extends StatelessWidget {
  const _QuickShortcut({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final readable = p.readableAccent(color);

    return GlassCard(
      onTap: onTap,
      accentColor: color,
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 13),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: p.isDark ? 0.18 : 0.14),
            ),
            child: Icon(icon, color: readable, size: 19),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected
              ? color.withValues(alpha: p.isDark ? 0.22 : 0.18)
              : p.chipFill,
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.7) : p.glassBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? p.textPrimary : p.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.accent});

  final CalendarEvent event;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final readable = p.readableAccent(accent);
    final festaColor = p.readableAccent(AppColors.rainbowYellow);

    return GlassCard(
      accentColor: accent,
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date Glass Tile
          Container(
            width: 56,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: accent.withValues(alpha: p.isDark ? 0.18 : 0.14),
              border: Border.all(color: accent.withValues(alpha: 0.45)),
            ),
            child: Column(
              children: [
                Text(
                  event.date.day.toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: readable,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  AppDateUtils.formatMonthShort(event.date),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (event.isFesta) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: AppColors.rainbowYellow.withValues(
                            alpha: p.isDark ? 0.22 : 0.20,
                          ),
                          border: Border.all(
                            color: AppColors.rainbowYellow.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Text(
                          'FESTA',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: festaColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    if ((event.nucleo ?? '').isNotEmpty)
                      Text(
                        event.nucleo!,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: readable,
                        ),
                      ),
                    const Spacer(),
                    if ((event.inicio ?? '').isNotEmpty)
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: p.textMuted,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            event.inicio!,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  event.atividade,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                if ((event.vibracoes ?? '').isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    event.vibracoes!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
                if ((event.responsavel ?? '').isNotEmpty ||
                    (event.gruposTrabalho ?? '').isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      if ((event.responsavel ?? '').isNotEmpty)
                        Text(
                          'Dirigente: ${event.responsavel}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: p.textMuted,
                          ),
                        ),
                      if ((event.gruposTrabalho ?? '').isNotEmpty)
                        Text(
                          'Grupo: ${event.gruposTrabalho}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: p.readableAccent(AppColors.rainbowGreen),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
