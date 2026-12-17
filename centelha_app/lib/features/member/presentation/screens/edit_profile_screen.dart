import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/cpf_utils.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/aurora_background.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_text_field.dart';
import '../../../../core/widgets/rainbow_button.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../domain/entities/member_profile.dart';
import '../providers/member_provider.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nomeController;
  late final TextEditingController _nascimentoController;
  late final TextEditingController _emailController;
  late final TextEditingController _cadastroController;
  late final TextEditingController _celularController;
  late final TextEditingController _telefoneController;
  late final TextEditingController _ruaController;
  late final TextEditingController _numeroController;
  late final TextEditingController _complementoController;
  late final TextEditingController _bairroController;
  late final TextEditingController _cepController;
  late final TextEditingController _cidadeController;
  late final TextEditingController _estadoController;

  MemberProfile? _initialProfile;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _nomeController = TextEditingController();
    _nascimentoController = TextEditingController();
    _emailController = TextEditingController();
    _cadastroController = TextEditingController();
    _celularController = TextEditingController();
    _telefoneController = TextEditingController();
    _ruaController = TextEditingController();
    _numeroController = TextEditingController();
    _complementoController = TextEditingController();
    _bairroController = TextEditingController();
    _cepController = TextEditingController();
    _cidadeController = TextEditingController();
    _estadoController = TextEditingController();
  }

  void _populateOnce(MemberProfile p) {
    if (_initialized) return;
    _initialized = true;
    _initialProfile = p;
    _nomeController.text = p.nome;
    _nascimentoController.text =
        p.dataNascimento != null ? AppDateUtils.formatDateBr(p.dataNascimento) : '';
    _emailController.text = p.email ?? '';
    _cadastroController.text = p.numeroCadastro;
    _celularController.text = p.celular ?? '';
    _telefoneController.text = p.telefone ?? '';
    _ruaController.text = p.rua ?? '';
    _numeroController.text = p.numero ?? '';
    _complementoController.text = p.complemento ?? '';
    _bairroController.text = p.bairro ?? '';
    _cepController.text = p.cep ?? '';
    _cidadeController.text = p.cidade ?? '';
    _estadoController.text = p.estado ?? '';
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _nascimentoController.dispose();
    _emailController.dispose();
    _cadastroController.dispose();
    _celularController.dispose();
    _telefoneController.dispose();
    _ruaController.dispose();
    _numeroController.dispose();
    _complementoController.dispose();
    _bairroController.dispose();
    _cepController.dispose();
    _cidadeController.dispose();
    _estadoController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final p = context.palette;
    final current =
        AppDateUtils.parseFlexibleDate(_nascimentoController.text) ??
            DateTime(1990, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1910),
      lastDate: DateTime.now(),
      builder: (ctx, child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: p.isDark
                ? ColorScheme.dark(
                    primary: AppColors.rainbowBlue,
                    surface: p.bgElevated,
                  )
                : ColorScheme.light(
                    primary: AppColors.rainbowIndigo,
                    surface: p.bgElevated,
                  ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      _nascimentoController.text = AppDateUtils.formatDateBr(picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _initialProfile == null) return;
    FocusScope.of(context).unfocus();

    final parsedBirth = _nascimentoController.text.trim().isEmpty
        ? null
        : AppDateUtils.parseFlexibleDate(_nascimentoController.text);

    if (_nascimentoController.text.trim().isNotEmpty && parsedBirth == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data de nascimento inválida. Use DD/MM/AAAA.'),
        ),
      );
      return;
    }

    final updated = _initialProfile!.copyWith(
      nome: _nomeController.text.trim(),
      dataNascimento: parsedBirth,
      email: _emailController.text.trim(),
      celular: _celularController.text.trim(),
      telefone: _telefoneController.text.trim(),
      rua: _ruaController.text.trim(),
      numero: _numeroController.text.trim(),
      complemento: _complementoController.text.trim(),
      bairro: _bairroController.text.trim(),
      cep: _cepController.text.trim(),
      cidade: _cidadeController.text.trim(),
      estado: _estadoController.text.trim().toUpperCase(),
    );

    final ok = await ref
        .read(memberActionControllerProvider.notifier)
        .saveProfile(updated);

    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dados pessoais atualizados no Supabase!'),
        ),
      );
      context.pop();
    } else {
      final err = ref.read(memberActionControllerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            err?.toString().replaceFirst('Exception: ', '') ??
                'Erro ao salvar alterações.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bundleAsync = ref.watch(memberBundleProvider);
    final isSaving = ref.watch(memberActionControllerProvider).isLoading;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Editar Dados Pessoais'),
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
          child: bundleAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.rainbowBlue),
            ),
            error: (err, _) => Center(
              child: Text(err.toString()),
            ),
            data: (bundle) {
              _populateOnce(bundle.profile);
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GlassCard(
                        showRainbowTopBar: true,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Identificação & Contato',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            GlassTextField(
                              controller: _cadastroController,
                              label: 'Nº de Cadastro',
                              prefixIcon: Icons.badge_outlined,
                              enabled: false,
                            ),
                            const SizedBox(height: 14),
                            GlassTextField(
                              controller: _nomeController,
                              label: 'Nome completo',
                              prefixIcon: Icons.person_outline_rounded,
                              textCapitalization: TextCapitalization.words,
                              validator: (v) => (v ?? '').trim().isEmpty
                                  ? 'Informe seu nome.'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            GlassTextField(
                              controller: _nascimentoController,
                              label: 'Data de nascimento',
                              hint: 'DD/MM/AAAA',
                              prefixIcon: Icons.cake_outlined,
                              keyboardType: TextInputType.number,
                              inputFormatters: [DateBrInputFormatter()],
                              suffixIcon: IconButton(
                                onPressed: _pickBirthDate,
                                icon: Icon(
                                  Icons.calendar_month_rounded,
                                  color: p.readableAccent(AppColors.rainbowBlue),
                                  size: 20,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            GlassTextField(
                              controller: _emailController,
                              label: 'E-mail',
                              prefixIcon: Icons.mail_outline_rounded,
                              keyboardType: TextInputType.emailAddress,
                            ),
                            const SizedBox(height: 14),
                            GlassTextField(
                              controller: _celularController,
                              label: 'Celular / WhatsApp',
                              hint: '(21) 99999-9999',
                              prefixIcon: Icons.smartphone_rounded,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [PhoneInputFormatter()],
                            ),
                            const SizedBox(height: 14),
                            GlassTextField(
                              controller: _telefoneController,
                              label: 'Telefone fixo',
                              hint: '(21) 3333-3333',
                              prefixIcon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [PhoneInputFormatter()],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      GlassCard(
                        accentColor: AppColors.rainbowGreen,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Endereço',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            GlassTextField(
                              controller: _ruaController,
                              label: 'Rua / Logradouro',
                              prefixIcon: Icons.signpost_outlined,
                              textCapitalization: TextCapitalization.words,
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: GlassTextField(
                                    controller: _numeroController,
                                    label: 'Número',
                                    prefixIcon: Icons.pin_outlined,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 3,
                                  child: GlassTextField(
                                    controller: _complementoController,
                                    label: 'Complemento',
                                    hint: 'Apto, Bloco...',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            GlassTextField(
                              controller: _bairroController,
                              label: 'Bairro',
                              prefixIcon: Icons.location_city_outlined,
                              textCapitalization: TextCapitalization.words,
                            ),
                            const SizedBox(height: 14),
                            GlassTextField(
                              controller: _cepController,
                              label: 'CEP',
                              hint: '00000-000',
                              prefixIcon: Icons.markunread_mailbox_outlined,
                              keyboardType: TextInputType.number,
                              inputFormatters: [CepInputFormatter()],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: GlassTextField(
                                    controller: _cidadeController,
                                    label: 'Cidade',
                                    prefixIcon: Icons.map_outlined,
                                    textCapitalization: TextCapitalization.words,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: GlassTextField(
                                    controller: _estadoController,
                                    label: 'Estado (UF)',
                                    hint: 'RJ',
                                    textCapitalization:
                                        TextCapitalization.characters,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      RainbowButton(
                        label: 'Salvar Alterações',
                        icon: Icons.save_outlined,
                        isLoading: isSaving,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
