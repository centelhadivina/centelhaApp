import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/aurora_background.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_text_field.dart';
import '../../../../core/widgets/rainbow_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../../scales/presentation/providers/scales_provider.dart';
import '../../../scales/presentation/widgets/pending_swap_requests_section.dart';
import '../../domain/entities/push_models.dart';
import '../providers/notifications_provider.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  final _targetCadastroCtrl = TextEditingController();

  String _targetType = 'all';
  String _selectedNucleo = 'CCU';
  String _category = 'aviso';
  String _route = '/notifications';

  bool _sendingServerTest = false;
  bool _sendingBroadcast = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _targetCadastroCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : null,
      ),
    );
  }

  Future<void> _enablePush() async {
    final err = await ref.read(pushControllerProvider.notifier).enablePush();
    if (!mounted) return;
    if (err != null) {
      _showSnack(err, isError: true);
    } else {
      _showSnack('Notificações ativadas com sucesso neste aparelho!');
    }
  }

  Future<void> _disablePush() async {
    final err = await ref.read(pushControllerProvider.notifier).disablePush();
    if (!mounted) return;
    if (err != null) {
      _showSnack(err, isError: true);
    } else {
      _showSnack('Notificações desativadas neste aparelho.');
    }
  }

  Future<void> _sendLocalTest() async {
    final err = await ref
        .read(pushControllerProvider.notifier)
        .sendLocalTestNotification();
    if (!mounted) return;
    if (err != null) {
      _showSnack(err, isError: true);
    } else {
      _showSnack('Notificação local disparada! Confira a barra do aparelho.');
    }
  }

  Future<void> _sendServerTest() async {
    setState(() => _sendingServerTest = true);
    try {
      final res = await ref
          .read(pushControllerProvider.notifier)
          .sendServerSelfTestPush();
      if (!mounted) return;
      if (res.sentCount > 0) {
        _showSnack(
          'Push enviado pelo servidor para ${res.sentCount} aparelho(s)!',
        );
      } else {
        _showSnack(
          'Nenhum aparelho ativo encontrado para sua conta no servidor.',
          isError: true,
        );
      }
    } catch (e) {
      _showSnack(
        'Erro ao testar push no servidor: ${e.toString().replaceFirst('Exception: ', '')}',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _sendingServerTest = false);
    }
  }

  Future<void> _sendBroadcast() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final String? targetValue;
    if (_targetType == 'nucleo') {
      targetValue = _selectedNucleo;
    } else if (_targetType == 'cadastro') {
      targetValue = _targetCadastroCtrl.text.trim();
    } else {
      targetValue = null;
    }

    setState(() => _sendingBroadcast = true);
    try {
      final res =
          await ref.read(pushControllerProvider.notifier).sendAdminBroadcast(
                title: _titleCtrl.text,
                body: _bodyCtrl.text,
                category: _category,
                targetType: _targetType,
                targetValue: targetValue,
                route: _route,
              );
      if (!mounted) return;
      _titleCtrl.clear();
      _bodyCtrl.clear();
      _targetCadastroCtrl.clear();

      if (res.totalTargets == 0) {
        _showSnack(
          'Comunicado salvo no histórico, mas nenhum aparelho está inscrito nesse público.',
        );
      } else {
        _showSnack(
          'Notificação enviada para ${res.sentCount} de ${res.totalTargets} aparelho(s)!',
        );
      }
    } catch (e) {
      _showSnack(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _sendingBroadcast = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final pushAsync = ref.watch(pushControllerProvider);
    final isAdmin = ref.watch(isPushAdminProvider).valueOrNull ?? false;
    final adminStats = ref.watch(pushAdminStatsProvider).valueOrNull;
    final notificationsAsync = ref.watch(appNotificationsListProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Notificações'),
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
            color: AppColors.rainbowBlue,
            backgroundColor: p.bgElevated,
            onRefresh: () async {
              await ref.read(pushControllerProvider.notifier).refreshState();
              ref.invalidate(pushAdminStatsProvider);
              ref.invalidate(mySwapRequestsProvider);
              final _ = await ref.refresh(appNotificationsListProvider.future);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 42),
              children: [
                const PendingSwapRequestsSection(),
                if (ref.watch(pendingReceivedSwapsProvider).isNotEmpty)
                  const SizedBox(height: 16),
                _DeviceStatusCard(
                  pushAsync: pushAsync,
                  sendingServerTest: _sendingServerTest,
                  onEnable: _enablePush,
                  onDisable: _disablePush,
                  onRefresh: () =>
                      ref.read(pushControllerProvider.notifier).refreshState(),
                  onLocalTest: _sendLocalTest,
                  onServerTest: _sendServerTest,
                ),
                const SizedBox(height: 22),

                if (isAdmin) ...[
                  const SectionHeader(
                    title: 'Enviar Notificação Push',
                    subtitle: 'Exclusivo para administradores e habilitados na Cláudia',
                    accentColor: AppColors.rainbowLilac,
                  ),
                  const SizedBox(height: 12),
                  _AdminSendCard(
                    formKey: _formKey,
                    titleCtrl: _titleCtrl,
                    bodyCtrl: _bodyCtrl,
                    targetCadastroCtrl: _targetCadastroCtrl,
                    targetType: _targetType,
                    selectedNucleo: _selectedNucleo,
                    category: _category,
                    route: _route,
                    stats: adminStats,
                    isSending: _sendingBroadcast,
                    onTargetTypeChanged: (v) => setState(() => _targetType = v),
                    onNucleoChanged: (v) => setState(() => _selectedNucleo = v),
                    onCategoryChanged: (v) => setState(() => _category = v),
                    onRouteChanged: (v) => setState(() => _route = v),
                    onSubmit: _sendBroadcast,
                  ),
                  const SizedBox(height: 24),
                ],

                const SectionHeader(
                  title: 'Histórico de Comunicados',
                  subtitle: 'Notificações enviadas pela Casa',
                  accentColor: AppColors.rainbowYellow,
                ),
                const SizedBox(height: 12),
                notificationsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.rainbowBlue,
                      ),
                    ),
                  ),
                  error: (err, _) => EmptyStateWidget(
                    icon: Icons.cloud_off_rounded,
                    title: 'Não foi possível carregar o histórico',
                    message: err.toString().replaceFirst('Exception: ', ''),
                    accentColor: AppColors.danger,
                    actionLabel: 'Tentar novamente',
                    onAction: () => ref.invalidate(appNotificationsListProvider),
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return const EmptyStateWidget(
                        icon: Icons.notifications_none_rounded,
                        title: 'Nenhuma notificação por enquanto',
                        message:
                            'Quando a secretaria enviar comunicados ou lembretes de festas e giras, eles aparecerão aqui.',
                        accentColor: AppColors.rainbowBlue,
                      );
                    }
                    return Column(
                      children: items
                          .map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _NotificationHistoryCard(item: item),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeviceStatusCard extends StatelessWidget {
  const _DeviceStatusCard({
    required this.pushAsync,
    required this.sendingServerTest,
    required this.onEnable,
    required this.onDisable,
    required this.onRefresh,
    required this.onLocalTest,
    required this.onServerTest,
  });

  final AsyncValue<WebPushBrowserState> pushAsync;
  final bool sendingServerTest;
  final VoidCallback onEnable;
  final VoidCallback onDisable;
  final VoidCallback onRefresh;
  final VoidCallback onLocalTest;
  final VoidCallback onServerTest;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isLoading = pushAsync.isLoading;
    final state =
        pushAsync.valueOrNull ?? const WebPushBrowserState.unsupported();

    final Color accent;
    final IconData statusIcon;
    final String statusTitle;
    final String statusSubtitle;

    if (state.needsIosInstall) {
      accent = AppColors.rainbowYellow;
      statusIcon = Icons.ios_share_rounded;
      statusTitle = 'Instale o App no iPhone / iPad';
      statusSubtitle =
          'No iOS, a Apple só libera notificações push depois de adicionar o app à Tela de Início.';
    } else if (state.isEnabled) {
      accent = AppColors.rainbowGreen;
      statusIcon = Icons.notifications_active_rounded;
      statusTitle = 'Notificações Ativadas';
      statusSubtitle =
          'Este aparelho (${_platformLabel(state.platform)}) está pronto para receber avisos da Casa mesmo com o app fechado.';
    } else if (state.isBlocked) {
      accent = AppColors.danger;
      statusIcon = Icons.notifications_off_rounded;
      statusTitle = 'Notificações Bloqueadas';
      statusSubtitle =
          'Você bloqueou as notificações neste navegador. Libere a permissão nas configurações do navegador ou do aparelho e toque em verificar.';
    } else if (!state.supported) {
      accent = AppColors.rainbowCoral;
      statusIcon = Icons.info_outline_rounded;
      statusTitle = 'Indisponível neste navegador';
      statusSubtitle =
          'Abra o app pelo Chrome/Edge (Android ou Desktop) ou instale o PWA no iOS 16.4+ para receber notificações push.';
    } else {
      accent = AppColors.rainbowBlue;
      statusIcon = Icons.notifications_outlined;
      statusTitle = 'Ativar Notificações Push';
      statusSubtitle =
          'Receba lembretes de festas, cursos, giras e comunicados importantes diretamente no seu aparelho.';
    }

    final readableAccent = p.readableAccent(accent);

    return GlassCard(
      showRainbowTopBar: true,
      accentColor: accent,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: p.isDark ? 0.18 : 0.14),
                ),
                child: Icon(statusIcon, color: readableAccent, size: 23),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      statusTitle,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      statusSubtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: p.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (state.needsIosInstall) ...[
            _IosInstallGuide(),
            const SizedBox(height: 12),
            GlassOutlineButton(
              label: 'Já instalei — verificar novamente',
              icon: Icons.refresh_rounded,
              accentColor: AppColors.rainbowYellow,
              onPressed: isLoading ? null : onRefresh,
            ),
          ] else if (state.isEnabled) ...[
            Row(
              children: [
                Expanded(
                  child: GlassOutlineButton(
                    label: 'Teste Local',
                    icon: Icons.touch_app_outlined,
                    accentColor: AppColors.rainbowBlue,
                    height: 44,
                    onPressed: isLoading ? null : onLocalTest,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlassOutlineButton(
                    label: sendingServerTest ? 'Enviando...' : 'Testar Push',
                    icon: Icons.send_rounded,
                    accentColor: AppColors.rainbowGreen,
                    height: 44,
                    onPressed: (isLoading || sendingServerTest)
                        ? null
                        : onServerTest,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GlassOutlineButton(
              label: 'Desativar neste aparelho',
              icon: Icons.notifications_off_outlined,
              accentColor: AppColors.danger,
              height: 44,
              onPressed: isLoading ? null : onDisable,
            ),
          ] else if (state.isBlocked) ...[
            GlassOutlineButton(
              label: 'Verificar permissão novamente',
              icon: Icons.refresh_rounded,
              accentColor: AppColors.rainbowCoral,
              onPressed: isLoading ? null : onRefresh,
            ),
          ] else if (state.supported) ...[
            RainbowButton(
              label: 'Ativar Notificações neste Aparelho',
              icon: Icons.notifications_active_rounded,
              isLoading: isLoading,
              onPressed: onEnable,
            ),
          ],
        ],
      ),
    );
  }

  String _platformLabel(String platform) {
    switch (platform) {
      case 'ios_pwa':
        return 'iPhone/iPad PWA';
      case 'android_pwa':
        return 'Android PWA';
      case 'android_web':
        return 'Android Navegador';
      case 'desktop_web':
        return 'Computador';
      default:
        return 'PWA';
    }
  }
}

class _IosInstallGuide extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    Widget step(String num, String text) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.rainbowYellow.withValues(
                  alpha: p.isDark ? 0.22 : 0.18,
                ),
              ),
              child: Text(
                num,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: p.readableAccent(AppColors.rainbowYellow),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 13,
                  color: p.textPrimary,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: p.chipFill,
        border: Border.all(color: p.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          step(
            '1',
            'Toque no botão Compartilhar (quadrado com seta para cima) na barra inferior do Safari.',
          ),
          step('2', 'Role e escolha "Adicionar à Tela de Início".'),
          step(
            '3',
            'Abra o app Centelha pelo ícone criado na Tela de Início e volte aqui para ativar.',
          ),
        ],
      ),
    );
  }
}

class _AdminSendCard extends StatelessWidget {
  const _AdminSendCard({
    required this.formKey,
    required this.titleCtrl,
    required this.bodyCtrl,
    required this.targetCadastroCtrl,
    required this.targetType,
    required this.selectedNucleo,
    required this.category,
    required this.route,
    required this.stats,
    required this.isSending,
    required this.onTargetTypeChanged,
    required this.onNucleoChanged,
    required this.onCategoryChanged,
    required this.onRouteChanged,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController titleCtrl;
  final TextEditingController bodyCtrl;
  final TextEditingController targetCadastroCtrl;
  final String targetType;
  final String selectedNucleo;
  final String category;
  final String route;
  final PushAdminStats? stats;
  final bool isSending;
  final ValueChanged<String> onTargetTypeChanged;
  final ValueChanged<String> onNucleoChanged;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onRouteChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return GlassCard(
      accentColor: AppColors.rainbowLilac,
      padding: const EdgeInsets.all(18),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (stats != null) ...[
              Row(
                children: [
                  Expanded(
                    child: _StatChip(
                      label: 'Inscritos',
                      value: '${stats!.totalDevices}',
                      color: AppColors.rainbowLilac,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatChip(
                      label: 'Android',
                      value: '${stats!.android}',
                      color: AppColors.rainbowGreen,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatChip(
                      label: 'iOS PWA',
                      value: '${stats!.iosPwa}',
                      color: AppColors.rainbowBlue,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            Text(
              'Público-alvo',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ChoicePill(
                  label: 'Todos',
                  selected: targetType == 'all',
                  color: AppColors.rainbowBlue,
                  onTap: () => onTargetTypeChanged('all'),
                ),
                _ChoicePill(
                  label: 'Por Núcleo',
                  selected: targetType == 'nucleo',
                  color: AppColors.rainbowGreen,
                  onTap: () => onTargetTypeChanged('nucleo'),
                ),
                _ChoicePill(
                  label: 'Cadastro Específico',
                  selected: targetType == 'cadastro',
                  color: AppColors.rainbowCoral,
                  onTap: () => onTargetTypeChanged('cadastro'),
                ),
              ],
            ),

            if (targetType == 'nucleo') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  _ChoicePill(
                    label: 'CCU',
                    selected: selectedNucleo == 'CCU',
                    color: AppColors.rainbowGreen,
                    onTap: () => onNucleoChanged('CCU'),
                  ),
                  const SizedBox(width: 8),
                  _ChoicePill(
                    label: 'CPO',
                    selected: selectedNucleo == 'CPO',
                    color: AppColors.rainbowYellow,
                    onTap: () => onNucleoChanged('CPO'),
                  ),
                ],
              ),
            ],

            if (targetType == 'cadastro') ...[
              const SizedBox(height: 12),
              GlassTextField(
                controller: targetCadastroCtrl,
                label: 'Número de Cadastro do Médium',
                hint: 'Ex.: 1234',
                prefixIcon: Icons.badge_outlined,
                validator: (v) {
                  if (targetType == 'cadastro' && (v ?? '').trim().isEmpty) {
                    return 'Informe o número de cadastro.';
                  }
                  return null;
                },
              ),
            ],

            const SizedBox(height: 14),
            Text(
              'Categoria',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ChoicePill(
                  label: 'Aviso',
                  selected: category == 'aviso',
                  color: AppColors.rainbowBlue,
                  onTap: () => onCategoryChanged('aviso'),
                ),
                _ChoicePill(
                  label: 'Festa',
                  selected: category == 'festa',
                  color: AppColors.rainbowYellow,
                  onTap: () => onCategoryChanged('festa'),
                ),
                _ChoicePill(
                  label: 'Curso',
                  selected: category == 'curso',
                  color: AppColors.rainbowGreen,
                  onTap: () => onCategoryChanged('curso'),
                ),
                _ChoicePill(
                  label: 'Advertência',
                  selected: category == 'advertencia',
                  color: AppColors.rainbowCoral,
                  onTap: () => onCategoryChanged('advertencia'),
                ),
              ],
            ),

            const SizedBox(height: 14),
            GlassTextField(
              controller: titleCtrl,
              label: 'Título da Notificação',
              hint: 'Ex.: Festa de Oxalá neste sábado',
              prefixIcon: Icons.title_rounded,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) {
                final text = (v ?? '').trim();
                if (text.isEmpty) return 'Informe o título.';
                if (text.length > 120) return 'Máximo de 120 caracteres.';
                return null;
              },
            ),
            const SizedBox(height: 12),
            GlassTextField(
              controller: bodyCtrl,
              label: 'Mensagem',
              hint: 'Digite o comunicado que aparecerá na tela bloqueada...',
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) {
                final text = (v ?? '').trim();
                if (text.isEmpty) return 'Informe a mensagem.';
                if (text.length > 500) return 'Máximo de 500 caracteres.';
                return null;
              },
            ),

            const SizedBox(height: 14),
            Text(
              'Abrir ao tocar na notificação',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ChoicePill(
                  label: 'Notificações',
                  selected: route == '/notifications',
                  color: AppColors.rainbowLilac,
                  onTap: () => onRouteChanged('/notifications'),
                ),
                _ChoicePill(
                  label: 'Início / Calendário',
                  selected: route == '/home',
                  color: AppColors.rainbowBlue,
                  onTap: () => onRouteChanged('/home'),
                ),
                _ChoicePill(
                  label: 'Advertências',
                  selected: route == '/warnings',
                  color: AppColors.rainbowCoral,
                  onTap: () => onRouteChanged('/warnings'),
                ),
              ],
            ),

            const SizedBox(height: 18),
            RainbowButton(
              label: 'Enviar Notificação Push',
              icon: Icons.campaign_rounded,
              isLoading: isSending,
              onPressed: onSubmit,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: color.withValues(alpha: p.isDark ? 0.14 : 0.10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: p.readableAccent(color),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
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
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected
              ? color.withValues(alpha: p.isDark ? 0.24 : 0.18)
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

class _NotificationHistoryCard extends StatelessWidget {
  const _NotificationHistoryCard({required this.item});

  final AppNotificationItem item;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (accent, icon, catLabel) = _categoryStyle(item.category);
    final readable = p.readableAccent(accent);
    final formattedDate = DateFormat('dd/MM/yyyy • HH:mm').format(item.createdAt);

    return GlassCard(
      accentColor: accent,
      onTap: item.route == '/escalas/status' || item.category == 'escala'
          ? () => context.push('/escalas/status')
          : null,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: accent.withValues(alpha: p.isDark ? 0.18 : 0.14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 13, color: readable),
                    const SizedBox(width: 5),
                    Text(
                      catLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: readable,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Text(
                _targetLabel(item),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: p.textMuted,
                ),
              ),
              const Spacer(),
              Text(
                formattedDate,
                style: TextStyle(
                  fontSize: 11,
                  color: p.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            item.title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            item.body,
            style: TextStyle(
              fontSize: 13,
              color: p.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  (Color, IconData, String) _categoryStyle(String cat) {
    switch (cat) {
      case 'festa':
        return (AppColors.rainbowYellow, Icons.celebration_outlined, 'Festa');
      case 'curso':
        return (AppColors.rainbowGreen, Icons.school_outlined, 'Curso');
      case 'advertencia':
        return (
          AppColors.rainbowCoral,
          Icons.warning_amber_rounded,
          'Advertência'
        );
      case 'escala':
        return (
          AppColors.rainbowCoral,
          Icons.swap_horiz_rounded,
          'Escala'
        );
      case 'geral':
        return (
          AppColors.rainbowLilac,
          Icons.notifications_outlined,
          'Geral'
        );
      default:
        return (AppColors.rainbowBlue, Icons.campaign_outlined, 'Aviso');
    }
  }

  String _targetLabel(AppNotificationItem item) {
    switch (item.targetType) {
      case 'nucleo':
        return '• Núcleo ${item.targetValue ?? ''}';
      case 'cadastro':
        return '• Individual';
      case 'self_test':
        return '• Teste';
      default:
        return '• Todos';
    }
  }
}
