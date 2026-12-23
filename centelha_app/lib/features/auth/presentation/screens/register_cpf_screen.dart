import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/cpf_utils.dart';
import '../../../../core/utils/member_status_utils.dart';
import '../../../../core/widgets/aurora_background.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_text_field.dart';
import '../../../../core/widgets/rainbow_button.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../domain/entities/cpf_lookup_result.dart';
import '../providers/auth_provider.dart';

class RegisterCpfScreen extends ConsumerStatefulWidget {
  const RegisterCpfScreen({super.key});

  @override
  ConsumerState<RegisterCpfScreen> createState() => _RegisterCpfScreenState();
}

class _RegisterCpfScreenState extends ConsumerState<RegisterCpfScreen> {
  final _cpfFormKey = GlobalKey<FormState>();
  final _accountFormKey = GlobalKey<FormState>();

  final _cpfController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  CpfLookupResult? _foundMember;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _cpfNotFoundMessage;

  @override
  void dispose() {
    _cpfController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _lookupCpf() async {
    if (!_cpfFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _cpfNotFoundMessage = null);

    final result = await ref
        .read(authControllerProvider.notifier)
        .findMemberByCpf(_cpfController.text);

    if (!mounted) return;
    if (result == null) {
      setState(() {
        _cpfNotFoundMessage =
            'CPF não encontrado no cadastro da Centelha. Verifique os dígitos ou procure a secretaria.';
      });
      return;
    }

    if (!result.isStatusAllowed) {
      setState(() {
        _cpfNotFoundMessage = MemberStatusUtils.deniedMessage(result.status);
      });
      return;
    }

    setState(() {
      _foundMember = result;
      if ((result.existingEmail ?? '').isNotEmpty &&
          result.existingEmail!.contains('@')) {
        _emailController.text = result.existingEmail!;
      }
    });
  }

  Future<void> _createAccount() async {
    if (_foundMember == null) return;
    if (!_accountFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final outcome = await ref
        .read(authControllerProvider.notifier)
        .signUpWithCpf(
          member: _foundMember!,
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (!mounted) return;
    if (outcome == null) {
      final err = ref.read(authControllerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            err?.toString().replaceFirst('Exception: ', '') ??
                'Erro ao criar usuário.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (outcome.requiresEmailConfirmation) {
      final p = context.palette;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: p.bgElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: p.glassBorder),
          ),
          title: Row(
            children: [
              Icon(
                Icons.mark_email_read_rounded,
                color: p.readableAccent(AppColors.rainbowGreen),
              ),
              const SizedBox(width: 10),
              const Expanded(child: Text('Confirme seu e-mail')),
            ],
          ),
          content: Text(
            'Acesso criado para ${_foundMember!.nome}!\n\n'
            'Enviamos um link de confirmação para ${_emailController.text.trim()}. '
            'Confirme seu e-mail e depois faça login.',
            style: TextStyle(color: p.textSecondary, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                context.go('/login');
              },
              child: Text(
                'Ir para o Login',
                style: TextStyle(
                  color: p.readableAccent(AppColors.rainbowGreen),
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cadastro criado com sucesso! Bem-vindo(a)!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isLoading = ref.watch(authControllerProvider).isLoading;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Criar Usuário'),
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _StepIndicator(step: _foundMember == null ? 1 : 2),
                    const SizedBox(height: 20),

                    if (_foundMember == null) ...[
                      GlassCard(
                        showRainbowTopBar: true,
                        padding: const EdgeInsets.all(22),
                        child: Form(
                          key: _cpfFormKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Localize seu cadastro',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Digite seu CPF para verificarmos seu registro na Centelha Divina.\n'
                                'Se você já possui login na Cláudia, volte e entre direto com seu e-mail e senha.',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: p.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 22),
                              GlassTextField(
                                controller: _cpfController,
                                label: 'CPF',
                                hint: '000.000.000-00',
                                prefixIcon: Icons.badge_outlined,
                                keyboardType: TextInputType.number,
                                inputFormatters: [CpfInputFormatter()],
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _lookupCpf(),
                                validator: (v) {
                                  final digits = CpfUtils.onlyDigits(v ?? '');
                                  if (digits.length != 11) {
                                    return 'Digite os 11 dígitos do CPF.';
                                  }
                                  if (!CpfUtils.isValidCpf(digits)) {
                                    return 'CPF inválido. Confira os números.';
                                  }
                                  return null;
                                },
                              ),
                              if (_cpfNotFoundMessage != null) ...[
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.all(13),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    color: AppColors.danger.withValues(
                                      alpha: p.isDark ? 0.14 : 0.10,
                                    ),
                                    border: Border.all(
                                      color: AppColors.danger.withValues(
                                        alpha: 0.45,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.error_outline_rounded,
                                        color: AppColors.danger,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          _cpfNotFoundMessage!,
                                          style: TextStyle(
                                            color: p.textPrimary,
                                            fontSize: 13,
                                            height: 1.35,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 22),
                              RainbowButton(
                                label: 'Buscar CPF',
                                icon: Icons.search_rounded,
                                isLoading: isLoading,
                                onPressed: _lookupCpf,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else ...[
                      GlassCard(
                        accentColor: AppColors.rainbowGreen,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(9),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.rainbowGreen.withValues(
                                      alpha: 0.18,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.verified_user_rounded,
                                    color: p.readableAccent(
                                      AppColors.rainbowGreen,
                                    ),
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Cadastro encontrado!',
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.readableAccent(
                                        AppColors.rainbowGreen,
                                      ),
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: isLoading
                                      ? null
                                      : () {
                                          setState(() {
                                            _foundMember = null;
                                            _emailController.clear();
                                            _passwordController.clear();
                                            _confirmPasswordController.clear();
                                          });
                                        },
                                  child: Text(
                                    'Trocar CPF',
                                    style: TextStyle(
                                      color: p.textSecondary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            _MemberInfoRow(
                              label: 'Nome',
                              value: _foundMember!.nome,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: _MemberInfoRow(
                                    label: 'Nº Cadastro',
                                    value: _foundMember!.numeroCadastro.isEmpty
                                        ? '—'
                                        : _foundMember!.numeroCadastro,
                                  ),
                                ),
                                if ((_foundMember!.nucleo ?? '').isNotEmpty)
                                  Expanded(
                                    child: _MemberInfoRow(
                                      label: 'Núcleo',
                                      value: _foundMember!.nucleo!,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      GlassCard(
                        showRainbowTopBar: true,
                        padding: const EdgeInsets.all(22),
                        child: Form(
                          key: _accountFormKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Defina seu e-mail e senha',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Esses dados serão usados para acessar o aplicativo.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: p.textMuted,
                                ),
                              ),
                              const SizedBox(height: 20),
                              GlassTextField(
                                controller: _emailController,
                                label: 'E-mail de acesso',
                                hint: 'seu.email@exemplo.com',
                                prefixIcon: Icons.mail_outline_rounded,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                validator: (v) {
                                  final value = (v ?? '').trim();
                                  if (value.isEmpty) {
                                    return 'Informe um e-mail.';
                                  }
                                  if (!value.contains('@') ||
                                      !value.contains('.')) {
                                    return 'Digite um e-mail válido.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              GlassTextField(
                                controller: _passwordController,
                                label: 'Crie uma senha',
                                hint: 'Mínimo 6 caracteres',
                                prefixIcon: Icons.lock_outline_rounded,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.next,
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: p.textSecondary,
                                    size: 20,
                                  ),
                                ),
                                validator: (v) {
                                  if ((v ?? '').length < 6) {
                                    return 'Use pelo menos 6 caracteres.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              GlassTextField(
                                controller: _confirmPasswordController,
                                label: 'Confirmar senha',
                                hint: 'Repita sua senha',
                                prefixIcon: Icons.lock_reset_rounded,
                                obscureText: _obscureConfirm,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _createAccount(),
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _obscureConfirm = !_obscureConfirm;
                                    });
                                  },
                                  icon: Icon(
                                    _obscureConfirm
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: p.textSecondary,
                                    size: 20,
                                  ),
                                ),
                                validator: (v) {
                                  if (v != _passwordController.text) {
                                    return 'As senhas não coincidem.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),
                              RainbowButton(
                                label: 'Criar meu acesso',
                                icon: Icons.check_circle_outline_rounded,
                                isLoading: isLoading,
                                onPressed: _createAccount,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StepPill(
            number: '1',
            label: 'Validar CPF',
            active: step >= 1,
            color: AppColors.rainbowCoral,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StepPill(
            number: '2',
            label: 'E-mail e Senha',
            active: step >= 2,
            color: AppColors.rainbowGreen,
          ),
        ),
      ],
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.number,
    required this.label,
    required this.active,
    required this.color,
  });

  final String number;
  final String label;
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: active
            ? color.withValues(alpha: p.isDark ? 0.16 : 0.14)
            : p.chipFill,
        border: Border.all(
          color: active ? color.withValues(alpha: 0.55) : p.glassBorder,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? color : p.chipFill,
            ),
            child: Center(
              child: Text(
                number,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : p.textMuted,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: active ? p.textPrimary : p.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberInfoRow extends StatelessWidget {
  const _MemberInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Column(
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
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
        ),
      ],
    );
  }
}
