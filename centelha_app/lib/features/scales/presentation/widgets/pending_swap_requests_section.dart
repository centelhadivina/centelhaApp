import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_text_field.dart';
import '../../../../core/widgets/rainbow_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../domain/entities/scale_swap_request.dart';
import '../providers/scales_provider.dart';

class PendingSwapRequestsSection extends ConsumerStatefulWidget {
  const PendingSwapRequestsSection({
    super.key,
    this.showHeader = true,
  });

  final bool showHeader;

  @override
  ConsumerState<PendingSwapRequestsSection> createState() =>
      _PendingSwapRequestsSectionState();
}

class _PendingSwapRequestsSectionState
    extends ConsumerState<PendingSwapRequestsSection> {
  String? _processingId;

  Future<void> _handleAccept(ScaleSwapRequest req) async {
    final p = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.bgElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: p.glassBorder),
        ),
        title: const Text('Aceitar troca de escala?'),
        content: Text(
          'Você confirma assumir a escala de ${req.solicitanteNome} no dia '
          '${AppDateUtils.formatDateBr(req.dataEscala)}?\n\n'
          'Ao confirmar, você, ${req.solicitanteNome}, a Secretaria e a Cambona Líder serão notificados.',
          style: TextStyle(color: p.textSecondary, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Confirmar e Aceitar',
              style: TextStyle(
                color: p.readableAccent(AppColors.rainbowGreen),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _processingId = req.id);
    final ok = await ref
        .read(scaleSwapControllerProvider.notifier)
        .respondSwap(swapId: req.id, accept: true);

    if (!mounted) return;
    setState(() => _processingId = null);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Troca aceita! Solicitante, você, Secretaria e Cambona Líder foram notificados.',
          ),
        ),
      );
    } else {
      final err = ref.read(scaleSwapControllerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            err?.toString().replaceFirst('Exception: ', '') ??
                'Erro ao aceitar troca.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _handleReject(ScaleSwapRequest req) async {
    final p = context.palette;
    final reasonCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.bgElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: p.glassBorder),
        ),
        title: const Text('Rejeitar troca de escala?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Solicitação de ${req.solicitanteNome} para o dia ${AppDateUtils.formatDateBr(req.dataEscala)}.',
              style: TextStyle(color: p.textSecondary, fontSize: 13.5),
            ),
            const SizedBox(height: 14),
            GlassTextField(
              controller: reasonCtrl,
              label: 'Motivo (opcional)',
              hint: 'Ex.: Não estarei disponível nessa data',
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Rejeitar',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();

    if (confirmed != true || !mounted) return;

    setState(() => _processingId = req.id);
    final ok = await ref
        .read(scaleSwapControllerProvider.notifier)
        .respondSwap(
          swapId: req.id,
          accept: false,
          rejectReason: reason.isEmpty ? null : reason,
        );

    if (!mounted) return;
    setState(() => _processingId = null);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Solicitação rejeitada. ${req.solicitanteNome} foi notificado(a).',
          ),
        ),
      );
    } else {
      final err = ref.read(scaleSwapControllerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            err?.toString().replaceFirst('Exception: ', '') ??
                'Erro ao rejeitar troca.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final pending = ref.watch(pendingReceivedSwapsProvider);
    if (pending.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showHeader) ...[
          const SectionHeader(
            title: 'Solicitações de Troca Pendentes',
            subtitle: 'Responda para confirmar ou recusar a troca',
            accentColor: AppColors.rainbowCoral,
          ),
          const SizedBox(height: 12),
        ],
        ...pending.map((req) {
          final isBusy = _processingId == req.id;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassCard(
              showRainbowTopBar: true,
              accentColor: AppColors.rainbowCoral,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: AppColors.rainbowCoral.withValues(
                            alpha: p.isDark ? 0.20 : 0.16,
                          ),
                          border: Border.all(
                            color: AppColors.rainbowCoral.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          'TROCA DE ESCALA',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: p.readableAccent(AppColors.rainbowCoral),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        AppDateUtils.formatDateBr(req.dataEscala),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: p.readableAccent(AppColors.rainbowYellow),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${req.solicitanteNome} solicitou troca com você',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Data da escala: ${AppDateUtils.formatDateBr(req.dataEscala)}'
                    '${(req.nucleo ?? '').isNotEmpty ? ' • Núcleo ${req.nucleo}' : ''}',
                    style: TextStyle(
                      fontSize: 13,
                      color: p.textSecondary,
                    ),
                  ),
                  if ((req.observacao ?? '').isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Obs.: ${req.observacao}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: p.textMuted,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: GlassOutlineButton(
                          label: 'Rejeitar',
                          icon: Icons.close_rounded,
                          accentColor: AppColors.danger,
                          height: 44,
                          onPressed: isBusy ? null : () => _handleReject(req),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: RainbowButton(
                          label: 'Aceitar',
                          icon: Icons.check_rounded,
                          height: 44,
                          isLoading: isBusy,
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF10B981),
                              AppColors.rainbowGreen,
                              AppColors.rainbowBlue,
                            ],
                          ),
                          onPressed: isBusy ? null : () => _handleAccept(req),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
