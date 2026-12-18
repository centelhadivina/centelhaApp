import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/rainbow_button.dart';
import '../../../../core/widgets/ribbon_badge.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/domain/entities/push_models.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../domain/entities/member_bundle.dart';
import '../providers/member_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _pickAndUploadPhoto(BuildContext context, WidgetRef ref) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 900,
      imageQuality: 85,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    final nameParts = picked.name.split('.');
    final ext = nameParts.length > 1 ? nameParts.last : 'jpg';

    final url = await ref
        .read(memberActionControllerProvider.notifier)
        .uploadPhoto(bytes: bytes, fileExtension: ext);

    if (!context.mounted) return;
    if (url != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto de perfil atualizada!')),
      );
    } else {
      final err = ref.read(memberActionControllerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            err?.toString().replaceFirst('Exception: ', '') ??
                'Erro ao enviar foto.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final p = context.palette;
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.bgElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: p.glassBorder),
        ),
        title: const Text('Sair do aplicativo?'),
        content: Text(
          'Você precisará entrar com seu e-mail e senha novamente.',
          style: TextStyle(color: p.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Sair',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (shouldLogout == true) {
      await ref.read(pushControllerProvider.notifier).disablePush();
      await ref.read(authControllerProvider.notifier).signOut();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final bundleAsync = ref.watch(memberBundleProvider);
    final actionLoading = ref.watch(memberActionControllerProvider).isLoading;
    final pushState = ref.watch(pushControllerProvider).valueOrNull;

    return RefreshIndicator(
      color: AppColors.rainbowGreen,
      backgroundColor: p.bgElevated,
      onRefresh: () => ref.refresh(memberBundleProvider.future),
      child: bundleAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.rainbowBlue),
        ),
        error: (err, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 100, 20, 120),
          children: [
            EmptyStateWidget(
              icon: Icons.person_off_outlined,
              title: 'Erro ao carregar perfil',
              message: err.toString().replaceFirst('Exception: ', ''),
              accentColor: AppColors.danger,
              actionLabel: 'Tentar novamente',
              onAction: () => ref.invalidate(memberBundleProvider),
            ),
          ],
        ),
        data: (bundle) => _ProfileContent(
          bundle: bundle,
          pushState: pushState,
          isUploading: actionLoading,
          onChangePhoto: () => _pickAndUploadPhoto(context, ref),
          onEdit: () => context.push('/edit-profile'),
          onOpenNotifications: () => context.push('/notifications'),
          onOpenWarnings: () => context.push('/warnings'),
          onOpenHelp: () => context.push('/help'),
          onSignOut: () => _confirmSignOut(context, ref),
        ),
      ),
    );
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({
    required this.bundle,
    required this.pushState,
    required this.isUploading,
    required this.onChangePhoto,
    required this.onEdit,
    required this.onOpenNotifications,
    required this.onOpenWarnings,
    required this.onOpenHelp,
    required this.onSignOut,
  });

  final MemberBundle bundle;
  final WebPushBrowserState? pushState;
  final bool isUploading;
  final VoidCallback onChangePhoto;
  final VoidCallback onEdit;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenWarnings;
  final VoidCallback onOpenHelp;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final profile = bundle.profile;
    final initials = _initials(profile.nome);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
      children: [
        // Header Profile Card
        GlassCard(
          showRainbowTopBar: true,
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 102,
                    height: 102,
                    padding: const EdgeInsets.all(3.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.rainbowPrism,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.rainbowIndigo.withValues(
                            alpha: p.isDark ? 0.4 : 0.22,
                          ),
                          blurRadius: 22,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Container(
                        color: p.bgMid,
                        child: isUploading
                            ? const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppColors.rainbowGreen,
                                ),
                              )
                            : (profile.photoUrl != null &&
                                    profile.photoUrl!.isNotEmpty)
                                ? Image.network(
                                    profile.photoUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        _AvatarFallback(initials: initials),
                                  )
                                : _AvatarFallback(initials: initials),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: GestureDetector(
                      onTap: isUploading ? null : onChangePhoto,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColors.rainbowPrimaryCta,
                          border: Border.all(color: p.bgDeep, width: 2.5),
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          size: 17,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                profile.nome,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (profile.numeroCadastro.isNotEmpty)
                    _SmallChip(
                      icon: Icons.tag_rounded,
                      label: 'Cadastro ${profile.numeroCadastro}',
                    ),
                  if ((profile.nucleo ?? '').isNotEmpty)
                    _SmallChip(
                      icon: Icons.temple_hindu_rounded,
                      label: profile.nucleo!,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              RibbonBadge(classification: bundle.history.grauFita),
              const SizedBox(height: 18),
              RainbowButton(
                label: 'Editar Dados Pessoais',
                icon: Icons.edit_outlined,
                height: 48,
                onPressed: onEdit,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Personal Info
        const SectionHeader(
          title: 'Dados Pessoais',
          subtitle: 'Informações sincronizadas com o Supabase',
          accentColor: AppColors.rainbowBlue,
        ),
        const SizedBox(height: 12),
        GlassCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              _InfoTile(
                icon: Icons.person_outline_rounded,
                label: 'Nome completo',
                value: profile.nome,
              ),
              const _DividerLine(),
              _InfoTile(
                icon: Icons.cake_outlined,
                label: 'Data de nascimento',
                value: AppDateUtils.formatDateBr(profile.dataNascimento),
              ),
              const _DividerLine(),
              _InfoTile(
                icon: Icons.mail_outline_rounded,
                label: 'E-mail',
                value: _display(profile.email),
              ),
              const _DividerLine(),
              _InfoTile(
                icon: Icons.badge_outlined,
                label: 'Nº de Cadastro',
                value: _display(profile.numeroCadastro),
              ),
              const _DividerLine(),
              _InfoTile(
                icon: Icons.phone_outlined,
                label: 'Telefone / Celular',
                value: _display(
                  [
                    if ((profile.celular ?? '').trim().isNotEmpty)
                      profile.celular!.trim(),
                    if ((profile.telefone ?? '').trim().isNotEmpty &&
                        profile.telefone?.trim() != profile.celular?.trim())
                      profile.telefone!.trim(),
                  ].join(' • '),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Address
        const SectionHeader(
          title: 'Endereço',
          accentColor: AppColors.rainbowGreen,
        ),
        const SizedBox(height: 12),
        GlassCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              _InfoTile(
                icon: Icons.signpost_outlined,
                label: 'Rua',
                value: _display(profile.rua),
              ),
              const _DividerLine(),
              Row(
                children: [
                  Expanded(
                    child: _InfoTile(
                      icon: Icons.pin_outlined,
                      label: 'Número',
                      value: _display(profile.numero),
                    ),
                  ),
                  Expanded(
                    child: _InfoTile(
                      icon: Icons.apartment_outlined,
                      label: 'Complemento',
                      value: _display(profile.complemento),
                    ),
                  ),
                ],
              ),
              const _DividerLine(),
              _InfoTile(
                icon: Icons.location_city_outlined,
                label: 'Bairro',
                value: _display(profile.bairro),
              ),
              const _DividerLine(),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: _InfoTile(
                      icon: Icons.map_outlined,
                      label: 'Cidade',
                      value: _display(profile.cidade),
                    ),
                  ),
                  Expanded(
                    child: _InfoTile(
                      icon: Icons.flag_outlined,
                      label: 'Estado',
                      value: _display(profile.estado),
                    ),
                  ),
                ],
              ),
              if ((profile.cep ?? '').trim().isNotEmpty) ...[
                const _DividerLine(),
                _InfoTile(
                  icon: Icons.markunread_mailbox_outlined,
                  label: 'CEP',
                  value: profile.cep!.trim(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Quick Links
        const SectionHeader(
          title: 'Mais Opções',
          accentColor: AppColors.rainbowLilac,
        ),
        const SizedBox(height: 12),
        GlassCard(
          onTap: onOpenNotifications,
          accentColor: pushState?.isEnabled == true
              ? AppColors.rainbowGreen
              : AppColors.rainbowBlue,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(
                pushState?.isEnabled == true
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_outlined,
                color: p.readableAccent(
                  pushState?.isEnabled == true
                      ? AppColors.rainbowGreen
                      : AppColors.rainbowBlue,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notificações Push (PWA)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      _pushSubtitle(pushState),
                      style: TextStyle(fontSize: 12.5, color: p.textMuted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textMuted),
            ],
          ),
        ),
        const SizedBox(height: 10),
        GlassCard(
          onTap: onOpenWarnings,
          accentColor: AppColors.rainbowCoral,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: p.readableAccent(AppColors.rainbowCoral),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Advertências e Suspensões',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      'Acompanhe seu histórico disciplinar',
                      style: TextStyle(fontSize: 12.5, color: p.textMuted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textMuted),
            ],
          ),
        ),
        const SizedBox(height: 10),
        GlassCard(
          onTap: onOpenHelp,
          accentColor: AppColors.rainbowYellow,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(
                Icons.help_outline_rounded,
                color: p.readableAccent(AppColors.rainbowYellow),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ajuda e Contatos da Casa',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      'Secretaria, financeiro, diretoria, site e WhatsApp',
                      style: TextStyle(fontSize: 12.5, color: p.textMuted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textMuted),
            ],
          ),
        ),
        const SizedBox(height: 20),
        GlassOutlineButton(
          label: 'Sair da Conta',
          icon: Icons.logout_rounded,
          accentColor: AppColors.danger,
          onPressed: onSignOut,
        ),
      ],
    );
  }

  String _pushSubtitle(WebPushBrowserState? state) {
    if (state == null) return 'Avisos de festas, cursos e comunicados';
    if (state.isEnabled) return 'Ativadas neste aparelho';
    if (state.needsIosInstall) {
      return 'Adicione à Tela de Início no iOS para ativar';
    }
    if (state.isBlocked) return 'Bloqueadas nas configurações do navegador';
    if (!state.supported) return 'Histórico de comunicados da Casa';
    return 'Toque para ativar neste aparelho';
  }

  String _display(String? v) {
    final s = (v ?? '').trim();
    return s.isEmpty ? 'Não informado' : s;
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'C';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          color: context.palette.textPrimary,
        ),
      ),
    );
  }
}

class _SmallChip extends StatelessWidget {
  const _SmallChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: p.chipFill,
        border: Border.all(color: p.glassBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: p.textSecondary),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: p.textMuted),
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

class _DividerLine extends StatelessWidget {
  const _DividerLine();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 14,
      color: context.palette.divider,
    );
  }
}
