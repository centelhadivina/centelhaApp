import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../domain/entities/consultation_item.dart';
import '../providers/consultations_provider.dart';

class ConsultationsScreen extends ConsumerWidget {
  const ConsultationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final consultationsAsync = ref.watch(myConsultationsProvider);

    return RefreshIndicator(
      color: AppColors.rainbowBlue,
      backgroundColor: p.bgElevated,
      onRefresh: () => ref.refresh(myConsultationsProvider.future),
      child: consultationsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.rainbowBlue),
        ),
        error: (err, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 100, 20, 120),
          children: [
            EmptyStateWidget(
              icon: Icons.event_busy_outlined,
              title: 'Erro ao carregar consultas',
              message: err.toString().replaceFirst('Exception: ', ''),
              accentColor: AppColors.danger,
              actionLabel: 'Tentar novamente',
              onAction: () => ref.invalidate(myConsultationsProvider),
            ),
          ],
        ),
        data: (items) {
          final rated = items.where((i) => i.rating != null).toList();
          final avgRating = rated.isEmpty
              ? null
              : rated.map((e) => e.rating!).reduce((a, b) => a + b) /
                  rated.length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
            children: [
              GlassCard(
                showRainbowTopBar: true,
                accentColor: AppColors.rainbowBlue,
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: _ConsultStat(
                        icon: Icons.assignment_turned_in_outlined,
                        label: 'Consultas Registradas',
                        value: '${items.length}',
                        color: AppColors.rainbowBlue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ConsultStat(
                        icon: Icons.star_rounded,
                        label: 'Avaliação Média',
                        value: avgRating != null
                            ? avgRating.toStringAsFixed(1)
                            : '—',
                        color: AppColors.rainbowYellow,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeader(
                title: 'Histórico de Consultas',
                subtitle: 'Dados sincronizados do Supabase',
                accentColor: AppColors.rainbowIndigo,
              ),
              const SizedBox(height: 12),
              if (items.isEmpty)
                const EmptyStateWidget(
                  icon: Icons.forum_outlined,
                  title: 'Nenhuma consulta encontrada',
                  message:
                      'Ainda não há consultas registradas vinculadas ao seu cadastro no sistema.',
                  accentColor: AppColors.rainbowBlue,
                )
              else
                ...items.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final item = entry.value;
                  final accent = AppColors
                      .rainbowList[idx % AppColors.rainbowList.length];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ConsultationCard(item: item, accent: accent),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _ConsultStat extends StatelessWidget {
  const _ConsultStat({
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: color.withValues(alpha: p.isDark ? 0.12 : 0.10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: readable, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: readable,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: p.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsultationCard extends StatelessWidget {
  const _ConsultationCard({required this.item, required this.accent});

  final ConsultationItem item;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final readable = p.readableAccent(accent);
    final starColor = p.readableAccent(AppColors.rainbowYellow);

    return GlassCard(
      accentColor: accent,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: accent.withValues(alpha: p.isDark ? 0.18 : 0.14),
                  border: Border.all(color: accent.withValues(alpha: 0.45)),
                ),
                child: Text(
                  item.sourceLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: readable,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if ((item.status ?? '').isNotEmpty)
                Text(
                  item.status!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              const Spacer(),
              if (item.date != null)
                Text(
                  AppDateUtils.formatDateBr(item.date),
                  style: TextStyle(
                    fontSize: 12,
                    color: p.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          if ((item.attendantOrConsultant ?? '').isNotEmpty ||
              (item.nucleo ?? '').isNotEmpty ||
              item.durationMinutes != null) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                if ((item.attendantOrConsultant ?? '').isNotEmpty)
                  _MetaChip(
                    icon: Icons.person_outline_rounded,
                    text: item.attendantOrConsultant!,
                  ),
                if ((item.nucleo ?? '').isNotEmpty)
                  _MetaChip(
                    icon: Icons.temple_hindu_outlined,
                    text: item.nucleo!,
                  ),
                if (item.durationMinutes != null)
                  _MetaChip(
                    icon: Icons.timer_outlined,
                    text: '${item.durationMinutes} min',
                  ),
              ],
            ),
          ],
          if (item.rating != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.star_rounded,
                  size: 16,
                  color: starColor,
                ),
                const SizedBox(width: 4),
                Text(
                  'Nota: ${item.rating!.toStringAsFixed(1)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: starColor,
                  ),
                ),
              ],
            ),
          ],
          if ((item.notes ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              item.notes!,
              style: TextStyle(
                fontSize: 13.5,
                color: p.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: p.textMuted),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 12.5,
            color: p.textSecondary,
          ),
        ),
      ],
    );
  }
}
