import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/ribbon_utils.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/ribbon_badge.dart';
import '../../../../core/widgets/section_header.dart';
import '../../domain/entities/spiritual_history.dart';
import '../providers/member_provider.dart';

class SpiritualHistoryScreen extends ConsumerWidget {
  const SpiritualHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final bundleAsync = ref.watch(memberBundleProvider);

    return RefreshIndicator(
      color: AppColors.rainbowLilac,
      backgroundColor: p.bgElevated,
      onRefresh: () => ref.refresh(memberBundleProvider.future),
      child: bundleAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.rainbowLilac),
        ),
        error: (err, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 100, 20, 120),
          children: [
            EmptyStateWidget(
              icon: Icons.auto_awesome_outlined,
              title: 'Erro ao carregar histórico espiritual',
              message: err.toString().replaceFirst('Exception: ', ''),
              accentColor: AppColors.danger,
              actionLabel: 'Tentar novamente',
              onAction: () => ref.invalidate(memberBundleProvider),
            ),
          ],
        ),
        data: (bundle) => _HistoryBody(history: bundle.history),
      ),
    );
  }
}

class _HistoryBody extends StatelessWidget {
  const _HistoryBody({required this.history});

  final SpiritualHistory history;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ribbon = RibbonUtils.resolve(history.grauFita);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
      children: [
        // Hero Banner: Grau de Fita & Dia de Desenvolvimento
        GlassCard(
          showRainbowTopBar: true,
          accentColor: ribbon.color,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ribbon.color.withValues(alpha: p.isDark ? 0.20 : 0.14),
                      border: Border.all(
                        color: ribbon.color.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: p.isDark
                          ? ribbon.secondaryColor
                          : p.readableAccent(ribbon.color),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Caminhada Mediúnica',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        RibbonBadge(classification: history.grauFita),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _HighlightPill(
                      icon: Icons.calendar_today_rounded,
                      label: 'Dia de Desenvolvimento',
                      value: _val(history.diaDesenvolvimento),
                      color: AppColors.rainbowBlue,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HighlightPill(
                      icon: Icons.temple_hindu_rounded,
                      label: 'Núcleo / Status',
                      value: [
                        if ((history.nucleo ?? '').isNotEmpty) history.nucleo!,
                        if ((history.status ?? '').isNotEmpty) history.status!,
                      ].isEmpty
                          ? 'Não informado'
                          : [
                              if ((history.nucleo ?? '').isNotEmpty)
                                history.nucleo!,
                              if ((history.status ?? '').isNotEmpty)
                                history.status!,
                            ].join(' • '),
                      color: AppColors.rainbowLilac,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Marcos & Batismo
        const SectionHeader(
          title: 'Entrada & Batismo',
          subtitle: 'Datas marcantes e padrinhos espirituais',
          accentColor: AppColors.rainbowCoral,
        ),
        const SizedBox(height: 12),
        GlassCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _DetailItem(
                      icon: Icons.door_front_door_outlined,
                      label: 'Data de Entrada',
                      value: AppDateUtils.formatDateBr(history.dataEntrada),
                      accent: AppColors.rainbowCoral,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DetailItem(
                      icon: Icons.water_drop_outlined,
                      label: 'Data de Batismo',
                      value: AppDateUtils.formatDateBr(history.dataBatismo),
                      accent: AppColors.rainbowBlue,
                    ),
                  ),
                ],
              ),
              const _SoftDivider(),
              _DetailItem(
                icon: Icons.favorite_border_rounded,
                label: 'Madrinha',
                value: _val(history.madrinha),
                accent: AppColors.rainbowRed,
              ),
              const _SoftDivider(),
              _DetailItem(
                icon: Icons.shield_outlined,
                label: 'Padrinho',
                value: _val(history.padrinho),
                accent: AppColors.rainbowIndigo,
              ),
              if (history.dataCoroacao != null) ...[
                const _SoftDivider(),
                _DetailItem(
                  icon: Icons.workspace_premium_outlined,
                  label: 'Coroação Sacerdotal',
                  value: AppDateUtils.formatDateBr(history.dataCoroacao),
                  accent: AppColors.rainbowYellow,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Orixás & Jogo de Orixá
        const SectionHeader(
          title: 'Coroa & Orixás',
          subtitle: 'Forças regentes e adjuntos',
          accentColor: AppColors.rainbowYellow,
        ),
        const SizedBox(height: 12),
        GlassCard(
          accentColor: AppColors.rainbowYellow,
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              _DetailItem(
                icon: Icons.event_available_rounded,
                label: 'Data do Jogo de Orixá',
                value: AppDateUtils.formatDateBr(history.dataJogoOrixa),
                accent: AppColors.rainbowYellow,
              ),
              const _SoftDivider(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _OrixaCard(
                      rank: '1º Orixá',
                      name: _val(history.primeiroOrixa),
                      adjunto: _val(history.adjuntoPrimeiroOrixa),
                      color: AppColors.rainbowRed,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _OrixaCard(
                      rank: '2º Orixá',
                      name: _val(history.segundoOrixa),
                      adjunto: _val(history.adjuntoSegundoOrixa),
                      color: AppColors.rainbowGreen,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: AppColors.rainbowLilac.withValues(
                    alpha: p.isDark ? 0.08 : 0.07,
                  ),
                  border: Border.all(
                    color: AppColors.rainbowLilac.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Outros Orixás (3º / 4º)',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: p.readableAccent(AppColors.rainbowLilac),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _val(history.outrosOrixas),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Grupos de Trabalho, Ação Social & Grupo Tarefa
        const SectionHeader(
          title: 'Grupos & Serviço',
          subtitle: 'Trabalho espiritual, ação social e grupo tarefa',
          accentColor: AppColors.rainbowGreen,
        ),
        const SizedBox(height: 12),
        GlassCard(
          accentColor: AppColors.rainbowGreen,
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              _DetailItem(
                icon: Icons.groups_outlined,
                label: 'Grupo de Trabalho Espiritual',
                value: history.grupoTrabalhoDisplay,
                accent: AppColors.rainbowGreen,
              ),
              const _SoftDivider(),
              _DetailItem(
                icon: Icons.volunteer_activism_outlined,
                label: 'Ação Social ou Grupo Tarefa',
                value: history.acaoSocialOuTarefaDisplay,
                accent: AppColors.rainbowCoral,
              ),
              if ((history.atividadeEspiritual ?? '').isNotEmpty) ...[
                const _SoftDivider(),
                _DetailItem(
                  icon: Icons.auto_awesome_outlined,
                  label: 'Atividade Espiritual',
                  value: history.atividadeEspiritual!,
                  accent: AppColors.rainbowBlue,
                ),
              ],
              if ((history.cargoLideranca ?? '').isNotEmpty) ...[
                const _SoftDivider(),
                _DetailItem(
                  icon: Icons.military_tech_outlined,
                  label: 'Cargo de Liderança',
                  value: history.cargoLideranca!,
                  accent: AppColors.rainbowYellow,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _val(String? s) {
    final clean = (s ?? '').trim();
    return clean.isEmpty ? 'Não informado' : clean;
  }
}

class _HighlightPill extends StatelessWidget {
  const _HighlightPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final readable = p.readableAccent(color);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: color.withValues(alpha: p.isDark ? 0.12 : 0.10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: readable),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: readable,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrixaCard extends StatelessWidget {
  const _OrixaCard({
    required this.rank,
    required this.name,
    required this.adjunto,
    required this.color,
  });

  final String rank;
  final String name;
  final String adjunto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final readable = p.readableAccent(color);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: color.withValues(alpha: p.isDark ? 0.12 : 0.09),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rank,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: readable,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            name,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Adjunto',
            style: TextStyle(
              fontSize: 11,
              color: p.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            adjunto,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  const _DetailItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final readable = p.readableAccent(accent);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: accent.withValues(alpha: p.isDark ? 0.14 : 0.12),
            ),
            child: Icon(icon, size: 18, color: readable),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: p.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SoftDivider extends StatelessWidget {
  const _SoftDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 18,
      color: context.palette.divider,
    );
  }
}
