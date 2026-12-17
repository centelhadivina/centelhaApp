import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/aurora_background.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../domain/entities/warnings_summary.dart';
import '../providers/warnings_provider.dart';

class WarningsScreen extends ConsumerWidget {
  const WarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final warningsAsync = ref.watch(warningsSummaryProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Advertências e Suspensões'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
        actions: const [
          ThemeToggleButton(),
          SizedBox(width: 6),
        ],
      ),
      body: AuroraBackground(
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.rainbowCoral,
            backgroundColor: p.bgElevated,
            onRefresh: () => ref.refresh(warningsSummaryProvider.future),
            child: warningsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.rainbowCoral),
              ),
              error: (err, _) => ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  EmptyStateWidget(
                    icon: Icons.warning_amber_rounded,
                    title: 'Erro ao carregar registros',
                    message: err.toString().replaceFirst('Exception: ', ''),
                    accentColor: AppColors.danger,
                    actionLabel: 'Tentar novamente',
                    onAction: () => ref.invalidate(warningsSummaryProvider),
                  ),
                ],
              ),
              data: (summary) => _WarningsBody(summary: summary),
            ),
          ),
        ),
      ),
    );
  }
}

class _WarningsBody extends StatelessWidget {
  const _WarningsBody({required this.summary});

  final WarningsSummary summary;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final statusColor = summary.emSuspensao
        ? AppColors.danger
        : (summary.warnings.isNotEmpty
            ? AppColors.rainbowYellow
            : AppColors.rainbowGreen);
    final statusReadable = p.readableAccent(statusColor);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      children: [
        // Summary Glass Card
        GlassCard(
          showRainbowTopBar: true,
          accentColor: statusColor,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: statusColor.withValues(
                        alpha: p.isDark ? 0.18 : 0.14,
                      ),
                    ),
                    child: Icon(
                      summary.emSuspensao
                          ? Icons.gpp_bad_outlined
                          : Icons.verified_user_outlined,
                      color: statusReadable,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Situação Disciplinar',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          summary.situacaoAtual ??
                              (summary.emSuspensao
                                  ? 'Suspensão Ativa'
                                  : 'Situação Regular'),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: statusReadable,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _MetricTile(
                      label: 'Advertências',
                      value: '${summary.warnings.length}',
                      color: AppColors.rainbowCoral,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MetricTile(
                      label: 'Suspensões',
                      value: '${summary.suspensions.length}',
                      color: AppColors.danger,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MetricTile(
                      label: 'Pontos/Ano',
                      value: '${summary.pontosAno}',
                      color: AppColors.rainbowYellow,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        if (summary.isEmpty)
          const EmptyStateWidget(
            icon: Icons.check_circle_outline_rounded,
            title: 'Nenhum registro encontrado',
            message:
                'Você não possui advertências ou suspensões registradas no sistema.',
            accentColor: AppColors.rainbowGreen,
          )
        else ...[
          if (summary.suspensions.isNotEmpty) ...[
            const SectionHeader(
              title: 'Suspensões',
              subtitle: 'Períodos e justificativas registradas',
              accentColor: AppColors.danger,
            ),
            const SizedBox(height: 12),
            ...summary.suspensions.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassCard(
                  accentColor: AppColors.danger,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.block_rounded,
                            color: AppColors.danger,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s.titulo,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          if ((s.status ?? '').isNotEmpty)
                            _StatusChip(
                              label: s.status!,
                              color: AppColors.danger,
                            ),
                        ],
                      ),
                      if (s.dataInicio != null || s.dataFim != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Período: ${AppDateUtils.formatDateBr(s.dataInicio, empty: '—')} até ${AppDateUtils.formatDateBr(s.dataFim, empty: '—')}',
                          style: TextStyle(
                            fontSize: 13,
                            color: p.readableAccent(AppColors.rainbowYellow),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      if ((s.justificativa ?? '').isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          s.justificativa!,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: p.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          const SectionHeader(
            title: 'Advertências',
            subtitle: 'Lista completa de registros',
            accentColor: AppColors.rainbowCoral,
          ),
          const SizedBox(height: 12),
          if (summary.warnings.isEmpty)
            const EmptyStateWidget(
              icon: Icons.verified_outlined,
              title: 'Sem advertências',
              message: 'Nenhuma advertência registrada no seu cadastro.',
              accentColor: AppColors.rainbowGreen,
            )
          else
            ...summary.warnings.map(
              (w) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassCard(
                  accentColor: AppColors.rainbowCoral,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              w.tipo,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          _StatusChip(
                            label: '${w.pontos} pts',
                            color: AppColors.rainbowYellow,
                          ),
                          const SizedBox(width: 6),
                          _StatusChip(
                            label: w.status,
                            color: AppColors.rainbowCoral,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        w.motivo,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: p.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 14,
                            color: p.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Responsável: ${w.responsavel}',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                          Text(
                            AppDateUtils.formatDateBr(w.data, empty: ''),
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final readable = p.readableAccent(color);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: color.withValues(alpha: p.isDark ? 0.12 : 0.10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: readable,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: p.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final readable = p.readableAccent(color);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: color.withValues(alpha: p.isDark ? 0.16 : 0.14),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: readable,
        ),
      ),
    );
  }
}
