import 'dart:async';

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
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../../member/presentation/providers/member_provider.dart';
import '../../domain/entities/scale_entry.dart';
import '../../domain/entities/scale_swap_request.dart';
import '../providers/scales_provider.dart';

class ScalesScreen extends ConsumerStatefulWidget {
  const ScalesScreen({
    super.key,
    this.initialTab = 0,
  });

  /// 0 = Minhas Escalas | 1 = Escalas Gerais | 2 = Solicitar Troca
  final int initialTab;

  @override
  ConsumerState<ScalesScreen> createState() => _ScalesScreenState();
}

class _ScalesScreenState extends ConsumerState<ScalesScreen> {
  late int _activeTab;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab.clamp(0, 2);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final pendingCount = ref.watch(pendingReceivedSwapsProvider).length;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Escalas'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
        actions: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                tooltip: 'Status das Trocas',
                onPressed: () => context.push('/escalas/status'),
                icon: Icon(
                  Icons.fact_check_outlined,
                  color: p.readableAccent(AppColors.rainbowGreen),
                  size: 22,
                ),
              ),
              if (pendingCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: AppColors.danger,
                    ),
                    child: Text(
                      '$pendingCount',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const ThemeToggleButton(),
          const SizedBox(width: 6),
        ],
      ),
      body: AuroraBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                child: _ScalesTabBar(
                  activeTab: _activeTab,
                  pendingCount: pendingCount,
                  onSelect: (idx) => setState(() => _activeTab = idx),
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _activeTab,
                  children: const [
                    _MyScalesTab(),
                    _GeneralScalesTab(),
                    _RequestSwapTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScalesTabBar extends StatelessWidget {
  const _ScalesTabBar({
    required this.activeTab,
    required this.pendingCount,
    required this.onSelect,
  });

  final int activeTab;
  final int pendingCount;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return GlassCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(5),
      child: Row(
        children: [
          _TabPill(
            label: 'Minhas Escalas',
            icon: Icons.event_note_rounded,
            selected: activeTab == 0,
            color: AppColors.rainbowBlue,
            onTap: () => onSelect(0),
            p: p,
          ),
          _TabPill(
            label: 'Escalas Gerais',
            icon: Icons.groups_rounded,
            selected: activeTab == 1,
            color: AppColors.rainbowLilac,
            onTap: () => onSelect(1),
            p: p,
          ),
          _TabPill(
            label: 'Trocar Escala',
            icon: Icons.swap_horiz_rounded,
            selected: activeTab == 2,
            color: AppColors.rainbowCoral,
            badgeCount: pendingCount,
            onTap: () => onSelect(2),
            p: p,
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
    required this.p,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  final AppPalette p;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final readable = p.readableAccent(color);

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected
                ? color.withValues(alpha: p.isDark ? 0.22 : 0.16)
                : Colors.transparent,
            border: selected
                ? Border.all(color: color.withValues(alpha: 0.55))
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    icon,
                    size: 19,
                    color: selected ? readable : p.textMuted,
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      right: -8,
                      top: -5,
                      child: Container(
                        width: 14,
                        height: 14,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.danger,
                        ),
                        child: Text(
                          '$badgeCount',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? p.textPrimary : p.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MyScalesTab extends ConsumerWidget {
  const _MyScalesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final scalesAsync = ref.watch(myScalesProvider);

    return RefreshIndicator(
      color: AppColors.rainbowBlue,
      backgroundColor: p.bgElevated,
      onRefresh: () => ref.refresh(myScalesProvider.future),
      child: scalesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.rainbowBlue),
        ),
        error: (err, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            EmptyStateWidget(
              icon: Icons.event_busy_outlined,
              title: 'Erro ao carregar suas escalas',
              message: err.toString().replaceFirst('Exception: ', ''),
              accentColor: AppColors.danger,
              actionLabel: 'Tentar novamente',
              onAction: () => ref.invalidate(myScalesProvider),
            ),
          ],
        ),
        data: (items) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: [
            const SectionHeader(
              title: 'Minhas Escalas',
              subtitle: 'Dias e funções em que você está escalado(a)',
              accentColor: AppColors.rainbowBlue,
            ),
            const SizedBox(height: 14),
            if (items.isEmpty)
              const EmptyStateWidget(
                icon: Icons.calendar_month_outlined,
                title: 'Suas escalas aparecerão aqui',
                message:
                    'Assim que a secretaria publicar suas escalas de trabalho, todas as datas e funções ficarão listadas aqui automaticamente.',
                accentColor: AppColors.rainbowBlue,
              )
            else
              ...items.asMap().entries.map((entry) {
                final accent = AppColors
                    .rainbowList[entry.key % AppColors.rainbowList.length];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ScaleEntryCard(entry: entry.value, accent: accent),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _GeneralScalesTab extends ConsumerStatefulWidget {
  const _GeneralScalesTab();

  @override
  ConsumerState<_GeneralScalesTab> createState() => _GeneralScalesTabState();
}

class _GeneralScalesTabState extends ConsumerState<_GeneralScalesTab> {
  final _searchCtrl = TextEditingController();
  String _nucleoFilter = 'TODOS';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final scalesAsync = ref.watch(generalScalesProvider);

    return RefreshIndicator(
      color: AppColors.rainbowLilac,
      backgroundColor: p.bgElevated,
      onRefresh: () => ref.refresh(generalScalesProvider.future),
      child: scalesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.rainbowLilac),
        ),
        error: (err, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            EmptyStateWidget(
              icon: Icons.groups_outlined,
              title: 'Erro ao carregar escalas gerais',
              message: err.toString().replaceFirst('Exception: ', ''),
              accentColor: AppColors.danger,
              actionLabel: 'Tentar novamente',
              onAction: () => ref.invalidate(generalScalesProvider),
            ),
          ],
        ),
        data: (allItems) {
          final query = _searchCtrl.text.trim().toLowerCase();
          final filtered = allItems.where((e) {
            if (_nucleoFilter != 'TODOS' &&
                (e.nucleo ?? '').toUpperCase() != _nucleoFilter) {
              return false;
            }
            if (query.isNotEmpty) {
              final hay =
                  '${e.nomeMembro} ${e.atividade} ${e.funcao ?? ''} ${AppDateUtils.formatDateBr(e.dataEscala)}'
                      .toLowerCase();
              return hay.contains(query);
            }
            return true;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            children: [
              const SectionHeader(
                title: 'Escalas Gerais da Casa',
                subtitle: 'Escalas publicadas para todos os médiuns',
                accentColor: AppColors.rainbowLilac,
              ),
              const SizedBox(height: 12),
              if (allItems.isNotEmpty) ...[
                GlassTextField(
                  controller: _searchCtrl,
                  label: 'Filtrar por médium, atividade ou data',
                  hint: 'Digite um nome ou data...',
                  prefixIcon: Icons.search_rounded,
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear_rounded, color: p.textMuted),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  onFieldSubmitted: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                Row(
                  children: ['TODOS', 'CCU', 'CPO'].map((n) {
                    final selected = _nucleoFilter == n;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _nucleoFilter = n),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: selected
                                ? AppColors.rainbowLilac.withValues(
                                    alpha: p.isDark ? 0.22 : 0.18,
                                  )
                                : p.chipFill,
                            border: Border.all(
                              color: selected
                                  ? AppColors.rainbowLilac.withValues(alpha: 0.65)
                                  : p.glassBorder,
                            ),
                          ),
                          child: Text(
                            n == 'TODOS' ? 'Todos' : n,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selected ? p.textPrimary : p.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
              ],
              if (filtered.isEmpty)
                EmptyStateWidget(
                  icon: Icons.groups_outlined,
                  title: allItems.isEmpty
                      ? 'Escalas gerais em breve'
                      : 'Nenhuma escala encontrada',
                  message: allItems.isEmpty
                      ? 'Quando as escalas gerais da Casa forem publicadas, todos os médiuns poderão consultar os dias e funções aqui.'
                      : 'Tente limpar a busca ou trocar o filtro de núcleo.',
                  accentColor: AppColors.rainbowLilac,
                )
              else
                ...filtered.asMap().entries.map((entry) {
                  final accent = AppColors
                      .rainbowList[entry.key % AppColors.rainbowList.length];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ScaleEntryCard(
                      entry: entry.value,
                      accent: accent,
                      showMemberName: true,
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _RequestSwapTab extends ConsumerStatefulWidget {
  const _RequestSwapTab();

  @override
  ConsumerState<_RequestSwapTab> createState() => _RequestSwapTabState();
}

class _RequestSwapTabState extends ConsumerState<_RequestSwapTab> {
  final _formKey = GlobalKey<FormState>();
  final _requesterCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _substituteCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();

  DateTime? _selectedDate;
  MediumOption? _selectedSubstitute;
  List<MediumOption> _suggestions = const [];
  bool _searchingMediums = false;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _requesterCtrl.dispose();
    _dateCtrl.dispose();
    _substituteCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final p = context.palette;
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      builder: (ctx, child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: p.isDark
                ? ColorScheme.dark(
                    primary: AppColors.rainbowCoral,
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
      setState(() {
        _selectedDate = picked;
        _dateCtrl.text = AppDateUtils.formatDateBr(picked);
      });
    }
  }

  void _onSearchMediumChanged(String value) {
    if (_selectedSubstitute != null && value.trim() != _selectedSubstitute!.nome) {
      setState(() => _selectedSubstitute = null);
    }
    _debounce?.cancel();
    final query = value.trim();
    if (query.length < 2) {
      setState(() {
        _suggestions = const [];
        _searchingMediums = false;
      });
      return;
    }

    setState(() => _searchingMediums = true);
    _debounce = Timer(const Duration(milliseconds: 280), () async {
      final results = await ref
          .read(scalesRepositoryProvider)
          .searchMediumsForSwap(query);
      if (!mounted) return;
      setState(() {
        _suggestions = results;
        _searchingMediums = false;
      });
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final parsedDate = _selectedDate ??
        AppDateUtils.parseFlexibleDate(_dateCtrl.text);
    if (parsedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe uma data válida no formato DD/MM/AAAA.'),
        ),
      );
      return;
    }

    if (_selectedSubstitute == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Selecione um médium da lista autocompletável para a troca.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final ok = await ref
        .read(scaleSwapControllerProvider.notifier)
        .sendSwapRequest(
          dataEscala: parsedDate,
          substituto: _selectedSubstitute!,
          observacao: _obsCtrl.text,
        );

    if (!mounted) return;
    if (ok) {
      final targetName = _selectedSubstitute!.nome;
      setState(() {
        _selectedDate = null;
        _selectedSubstitute = null;
        _suggestions = const [];
        _dateCtrl.clear();
        _substituteCtrl.clear();
        _obsCtrl.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Solicitação enviada! $targetName recebeu uma notificação para aceitar ou rejeitar.',
          ),
        ),
      );
    } else {
      final err = ref.read(scaleSwapControllerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            err?.toString().replaceFirst('Exception: ', '') ??
                'Erro ao enviar solicitação de troca.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final member = ref.watch(memberBundleProvider).valueOrNull;
    final isSubmitting = ref.watch(scaleSwapControllerProvider).isLoading;
    final pendingCount = ref.watch(pendingReceivedSwapsProvider).length;

    final autoRequester = member != null
        ? (member.profile.numeroCadastro.isNotEmpty
            ? '${member.profile.nome} (Cad. ${member.profile.numeroCadastro})'
            : member.profile.nome)
        : 'Carregando...';

    if (_requesterCtrl.text != autoRequester) {
      _requesterCtrl.text = autoRequester;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      children: [
        const SectionHeader(
          title: 'Solicitar Troca de Escala',
          subtitle: 'Envie o pedido diretamente ao médium que fará a troca',
          accentColor: AppColors.rainbowCoral,
        ),
        const SizedBox(height: 12),

        GlassCard(
          showRainbowTopBar: true,
          accentColor: AppColors.rainbowCoral,
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Nome do médium solicitante (automático do usuário logado)
                GlassTextField(
                  controller: _requesterCtrl,
                  label: 'Médium Solicitante (automático)',
                  prefixIcon: Icons.person_pin_outlined,
                  enabled: false,
                ),
                const SizedBox(height: 15),

                // 2. Data da escala a ser trocada
                GlassTextField(
                  controller: _dateCtrl,
                  label: 'Data da escala a ser trocada',
                  hint: 'DD/MM/AAAA',
                  prefixIcon: Icons.event_outlined,
                  keyboardType: TextInputType.number,
                  inputFormatters: [DateBrInputFormatter()],
                  suffixIcon: IconButton(
                    onPressed: _pickDate,
                    icon: Icon(
                      Icons.calendar_month_rounded,
                      color: p.readableAccent(AppColors.rainbowCoral),
                      size: 20,
                    ),
                  ),
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) {
                      return 'Informe a data da escala.';
                    }
                    if (AppDateUtils.parseFlexibleDate(v) == null) {
                      return 'Data inválida. Use DD/MM/AAAA.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),

                // 3. Campo autocompletável do médium que vai trocar
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 7),
                      child: Text(
                        'Médium que vai trocar',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                    TextFormField(
                      controller: _substituteCtrl,
                      onChanged: _onSearchMediumChanged,
                      textCapitalization: TextCapitalization.words,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Digite o nome ou nº de cadastro...',
                        hintStyle: TextStyle(
                          color: p.textMuted.withValues(alpha: 0.78),
                          fontSize: 14,
                        ),
                        prefixIcon: Icon(
                          Icons.person_search_rounded,
                          color: p.textSecondary,
                          size: 20,
                        ),
                        suffixIcon: _searchingMediums
                            ? const Padding(
                                padding: EdgeInsets.all(13),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.rainbowCoral,
                                  ),
                                ),
                              )
                            : (_selectedSubstitute != null
                                ? Icon(
                                    Icons.check_circle_rounded,
                                    color: p.readableAccent(
                                      AppColors.rainbowGreen,
                                    ),
                                    size: 21,
                                  )
                                : null),
                        filled: true,
                        fillColor: p.inputFill,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 15,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: p.glassBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: _selectedSubstitute != null
                                ? AppColors.rainbowGreen.withValues(alpha: 0.65)
                                : p.glassBorder,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: AppColors.rainbowCoral,
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (_selectedSubstitute == null) {
                          return 'Digite e selecione o médium na lista.';
                        }
                        return null;
                      },
                    ),
                    if (_selectedSubstitute != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: AppColors.rainbowGreen.withValues(
                            alpha: p.isDark ? 0.16 : 0.12,
                          ),
                          border: Border.all(
                            color: AppColors.rainbowGreen.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.verified_outlined,
                              size: 17,
                              color: p.readableAccent(AppColors.rainbowGreen),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${_selectedSubstitute!.nome} • ${_selectedSubstitute!.subtitle}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedSubstitute = null;
                                  _substituteCtrl.clear();
                                  _suggestions = const [];
                                });
                              },
                              child: Icon(
                                Icons.close_rounded,
                                size: 17,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_selectedSubstitute == null && _suggestions.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 220),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: p.bgElevated,
                          border: Border.all(color: p.glassBorderBright),
                          boxShadow: [
                            BoxShadow(
                              color: p.shadowColor,
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          itemCount: _suggestions.length,
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            color: p.divider,
                          ),
                          itemBuilder: (ctx, i) {
                            final opt = _suggestions[i];
                            return ListTile(
                              dense: true,
                              leading: CircleAvatar(
                                radius: 16,
                                backgroundColor: AppColors.rainbowIndigo
                                    .withValues(alpha: 0.18),
                                child: Text(
                                  opt.nome.isEmpty
                                      ? 'M'
                                      : opt.nome[0].toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: p.readableAccent(
                                      AppColors.rainbowIndigo,
                                    ),
                                  ),
                                ),
                              ),
                              title: Text(
                                opt.nome,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                              subtitle: opt.subtitle.isNotEmpty
                                  ? Text(
                                      opt.subtitle,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.textMuted,
                                      ),
                                    )
                                  : null,
                              onTap: () {
                                setState(() {
                                  _selectedSubstitute = opt;
                                  _substituteCtrl.text = opt.nome;
                                  _suggestions = const [];
                                });
                                FocusScope.of(context).unfocus();
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 15),

                // 4. Observação opcional
                GlassTextField(
                  controller: _obsCtrl,
                  label: 'Observação (opcional)',
                  hint: 'Ex.: Troca de função ou horário específico',
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 20),

                // Botão ENVIAR + Botão STATUS
                RainbowButton(
                  label: 'Enviar Solicitação',
                  icon: Icons.send_rounded,
                  isLoading: isSubmitting,
                  onPressed: _submit,
                ),
                const SizedBox(height: 12),
                GlassOutlineButton(
                  label: pendingCount > 0
                      ? 'Status das Trocas ($pendingCount pendente${pendingCount > 1 ? 's' : ''})'
                      : 'Ver Status das Trocas',
                  icon: Icons.fact_check_outlined,
                  accentColor: pendingCount > 0
                      ? AppColors.rainbowCoral
                      : AppColors.rainbowBlue,
                  onPressed: () => context.push('/escalas/status'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          accentColor: AppColors.rainbowGreen,
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.notifications_active_outlined,
                color: p.readableAccent(AppColors.rainbowGreen),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Ao enviar, o médium escolhido recebe uma notificação para Aceitar ou Rejeitar. '
                  'Quando aceita, você, o colega, a Secretaria e a Cambona Líder são notificados automaticamente.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.textSecondary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ScaleEntryCard extends StatelessWidget {
  const _ScaleEntryCard({
    required this.entry,
    required this.accent,
    this.showMemberName = false,
  });

  final ScaleEntry entry;
  final Color accent;
  final bool showMemberName;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final readable = p.readableAccent(accent);

    return GlassCard(
      accentColor: accent,
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: accent.withValues(alpha: p.isDark ? 0.18 : 0.14),
              border: Border.all(color: accent.withValues(alpha: 0.45)),
            ),
            child: Column(
              children: [
                Text(
                  entry.dataEscala.day.toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: readable,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  AppDateUtils.formatMonthShort(entry.dataEscala),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if ((entry.nucleo ?? '').isNotEmpty)
                      Text(
                        entry.nucleo!,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: readable,
                        ),
                      ),
                    const Spacer(),
                    if ((entry.horario ?? '').isNotEmpty)
                      Text(
                        entry.horario!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  entry.atividade,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                if (showMemberName && entry.nomeMembro.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Médium: ${entry.nomeMembro}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                ],
                if ((entry.funcao ?? '').isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Função: ${entry.funcao}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.textMuted,
                    ),
                  ),
                ],
                if ((entry.observacoes ?? '').isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    entry.observacoes!,
                    style: TextStyle(
                      fontSize: 12,
                      color: p.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
