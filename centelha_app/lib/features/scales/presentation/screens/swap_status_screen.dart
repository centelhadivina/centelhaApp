import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/aurora_background.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../../member/presentation/providers/member_provider.dart';
import '../../domain/entities/scale_swap_request.dart';
import '../providers/scales_provider.dart';
import '../widgets/pending_swap_requests_section.dart';

class SwapStatusScreen extends ConsumerWidget {
  const SwapStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final swapsAsync = ref.watch(mySwapRequestsProvider);
    final myCad =
        ref.watch(memberBundleProvider).valueOrNull?.profile.numeroCadastro ?? '';

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Status das Trocas'),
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
            onRefresh: () => ref.refresh(mySwapRequestsProvider.future),
            child: swapsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.rainbowCoral),
              ),
              error: (err, _) => ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  EmptyStateWidget(
                    icon: Icons.swap_horiz_rounded,
                    title: 'Erro ao carregar trocas',
                    message: err.toString().replaceFirst('Exception: ', ''),
                    accentColor: AppColors.danger,
                    actionLabel: 'Tentar novamente',
                    onAction: () => ref.invalidate(mySwapRequestsProvider),
                  ),
                ],
              ),
              data: (allSwaps) {
                final nonPendingOrSent = allSwaps
                    .where(
                      (r) =>
                          !(r.status == ScaleSwapStatus.pendente &&
                              r.isReceivedBy(myCad)),
                    )
                    .toList();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                  children: [
                    // 1. Pendentes recebidas (com Aceitar / Rejeitar)
                    const PendingSwapRequestsSection(),
                    if (ref.watch(pendingReceivedSwapsProvider).isNotEmpty)
                      const SizedBox(height: 16),

                    // 2. Histórico de trocas enviadas e respondidas
                    const SectionHeader(
                      title: 'Minhas Solicitações & Histórico',
                      subtitle: 'Acompanhe o status de todas as trocas',
                      accentColor: AppColors.rainbowBlue,
                    ),
                    const SizedBox(height: 12),

                    if (allSwaps.isEmpty)
                      const EmptyStateWidget(
                        icon: Icons.swap_horiz_rounded,
                        title: 'Nenhuma troca registrada',
                        message:
                            'Quando você solicitar ou receber uma troca de escala, o andamento aparecerá aqui.',
                        accentColor: AppColors.rainbowBlue,
                      )
                    else if (nonPendingOrSent.isEmpty)
                      const EmptyStateWidget(
                        icon: Icons.mark_chat_unread_outlined,
                        title: 'Responda acima',
                        message:
                            'Você possui solicitação pendente aguardando sua resposta acima.',
                        accentColor: AppColors.rainbowCoral,
                      )
                    else
                      ...nonPendingOrSent.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _SwapHistoryCard(
                            item: item,
                            myCadastro: myCad,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SwapHistoryCard extends StatelessWidget {
  const _SwapHistoryCard({
    required this.item,
    required this.myCadastro,
  });

  final ScaleSwapRequest item;
  final String myCadastro;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isMine = item.isSentBy(myCadastro);

    final Color statusColor;
    final IconData statusIcon;
    switch (item.status) {
      case ScaleSwapStatus.aceita:
        statusColor = AppColors.rainbowGreen;
        statusIcon = Icons.check_circle_outline_rounded;
      case ScaleSwapStatus.rejeitada:
        statusColor = AppColors.danger;
        statusIcon = Icons.cancel_outlined;
      case ScaleSwapStatus.cancelada:
        statusColor = AppColors.textMuted;
        statusIcon = Icons.block_rounded;
      case ScaleSwapStatus.pendente:
        statusColor = AppColors.rainbowYellow;
        statusIcon = Icons.hourglass_top_rounded;
    }

    final readable = p.readableAccent(statusColor);

    return GlassCard(
      accentColor: statusColor,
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
                  color: statusColor.withValues(alpha: p.isDark ? 0.18 : 0.14),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 13.5, color: readable),
                    const SizedBox(width: 5),
                    Text(
                      item.status.label.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: readable,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isMine ? 'Enviada por você' : 'Recebida',
                style: TextStyle(
                  fontSize: 11.5,
                  color: p.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                AppDateUtils.formatDateBr(item.dataEscala),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: p.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${item.solicitanteNome}  ⇄  ${item.substitutoNome}',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          if ((item.observacao ?? '').isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              'Obs.: ${item.observacao}',
              style: TextStyle(
                fontSize: 12.5,
                color: p.textSecondary,
              ),
            ),
          ],
          if ((item.motivoRejeicao ?? '').isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              'Motivo da recusa: ${item.motivoRejeicao}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (item.respondidoEm != null) ...[
            const SizedBox(height: 6),
            Text(
              'Respondida em ${AppDateUtils.formatDateTimeBr(item.respondidoEm)}',
              style: TextStyle(
                fontSize: 11.5,
                color: p.textMuted,
              ),
            ),
          ] else if (item.createdAt != null) ...[
            const SizedBox(height: 6),
            Text(
              'Solicitada em ${AppDateUtils.formatDateTimeBr(item.createdAt)}',
              style: TextStyle(
                fontSize: 11.5,
                color: p.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
