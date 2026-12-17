import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_text_field.dart';
import '../../../../core/widgets/rainbow_button.dart';
import '../../../../core/widgets/ribbon_badge.dart';
import '../../../../core/widgets/section_header.dart';
import '../../domain/entities/guide_entry.dart';
import '../../domain/entities/member_bundle.dart';
import '../providers/member_provider.dart';

class GuidesScreen extends ConsumerWidget {
  const GuidesScreen({super.key});

  Future<void> _openEditGuideSheet(
    BuildContext context,
    WidgetRef ref,
    MemberBundle bundle,
    GuideEntry guide,
  ) async {
    final controller = TextEditingController(
      text: guide.guideName.trim() == 'A CONFIRMAR' ? '' : guide.guideName,
    );
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer(
          builder: (ctx, sheetRef, _) {
            final isSaving =
                sheetRef.watch(memberActionControllerProvider).isLoading;
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: GlassCard(
                showRainbowTopBar: true,
                accentColor: guide.accentColor,
                fillColor: AppColors.bgElevated.withValues(alpha: 0.94),
                padding: const EdgeInsets.all(22),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: guide.accentColor.withValues(alpha: 0.18),
                            ),
                            child: Icon(
                              guide.icon,
                              color: guide.accentColor,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  guide.falangeName,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const Text(
                                  'Editar nome do Guia Espiritual',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      GlassTextField(
                        controller: controller,
                        label: 'Nome do Guia',
                        hint: 'Ex.: Caboclo Sete Flechas',
                        prefixIcon: Icons.auto_awesome_outlined,
                        textCapitalization: TextCapitalization.words,
                        validator: (v) {
                          if ((v ?? '').trim().isEmpty) {
                            return 'Informe o nome do guia.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      RainbowButton(
                        label: 'Salvar no Supabase',
                        icon: Icons.check_rounded,
                        isLoading: isSaving,
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          final ok = await sheetRef
                              .read(memberActionControllerProvider.notifier)
                              .saveGuideName(
                                bundle: bundle,
                                guide: guide,
                                newGuideName: controller.text,
                              );
                          if (!ctx.mounted) return;
                          if (ok) {
                            Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Guia de ${guide.falangeName} atualizado!',
                                ),
                              ),
                            );
                          } else {
                            final err = sheetRef
                                .read(memberActionControllerProvider)
                                .error;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  err?.toString().replaceFirst(
                                        'Exception: ',
                                        '',
                                      ) ??
                                      'Erro ao salvar guia.',
                                ),
                                backgroundColor:
                                    AppColors.danger.withValues(alpha: 0.9),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bundleAsync = ref.watch(memberBundleProvider);

    return RefreshIndicator(
      color: AppColors.rainbowGreen,
      backgroundColor: AppColors.bgElevated,
      onRefresh: () => ref.refresh(memberBundleProvider.future),
      child: bundleAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.rainbowGreen),
        ),
        error: (err, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 100, 20, 120),
          children: [
            EmptyStateWidget(
              icon: Icons.auto_awesome_outlined,
              title: 'Erro ao carregar guias',
              message: err.toString().replaceFirst('Exception: ', ''),
              accentColor: AppColors.danger,
              actionLabel: 'Tentar novamente',
              onAction: () => ref.invalidate(memberBundleProvider),
            ),
          ],
        ),
        data: (bundle) {
          if (!bundle.canAccessGuides) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 60, 20, 120),
              children: [
                EmptyStateWidget(
                  icon: Icons.lock_outline_rounded,
                  title: 'Acesso exclusivo para Fita Verde e Amarela',
                  message:
                      'A tela "Meus Guias" é habilitada para médiuns que possuem Grau Verde ou Grau Amarelo.\n\n'
                      'Seu grau atual: ${bundle.history.grauFita ?? "Não informado"}.',
                  accentColor: AppColors.rainbowYellow,
                ),
              ],
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
            children: [
              GlassCard(
                showRainbowTopBar: true,
                accentColor: AppColors.rainbowGreen,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Meus Guias de Trabalho',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        RibbonBadge(
                          classification: bundle.history.grauFita,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Toque no ícone de edição em qualquer falange para atualizar o nome do seu guia diretamente no banco da casa.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeader(
                title: 'Falanges & Guias',
                subtitle: '7 linhas espirituais registradas',
                accentColor: AppColors.rainbowYellow,
              ),
              const SizedBox(height: 12),
              ...bundle.guides.map(
                (guide) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassCard(
                    accentColor: guide.accentColor,
                    onTap: () => _openEditGuideSheet(context, ref, bundle, guide),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: guide.accentColor.withValues(alpha: 0.16),
                            border: Border.all(
                              color: guide.accentColor.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Icon(
                            guide.icon,
                            color: guide.accentColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                guide.falangeName,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: guide.accentColor,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                guide.isDefined
                                    ? guide.guideName
                                    : (guide.guideName.trim().isNotEmpty
                                        ? guide.guideName.trim()
                                        : 'Toque para informar o guia'),
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: guide.isDefined
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: guide.isDefined
                                      ? AppColors.textPrimary
                                      : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.white.withValues(alpha: 0.08),
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          child: const Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
