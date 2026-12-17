import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/entities/home_feed.dart';

class HomeRemoteDataSource {
  HomeRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<HomeFeedData> fetchHomeFeed() async {
    final events = <CalendarEvent>[];
    final notices = <HouseNotice>[];

    // 1. Carrega eventos e festas de `calendario_2026`
    try {
      final rows = await _client
          .from('calendario_2026')
          .select(
            'id, data, dia_semana, nucleo, inicio, atividade, vibracoes, responsavel, grupos_trabalho',
          )
          .not('atividade', 'is', null)
          .order('id', ascending: true);

      for (final row in rows) {
        final parsedDate =
            AppDateUtils.parseCalendar2026Date(row['data']?.toString());
        if (parsedDate == null) continue;

        final diaSemana = (row['dia_semana'] ?? '').toString().trim();
        final atividades = _splitLines(row['atividade']);
        final nucleos = _splitLines(row['nucleo']);
        final inicios = _splitLines(row['inicio']);
        final vibracoes = _splitLines(row['vibracoes']);
        final responsaveis = _splitLines(row['responsavel']);
        final grupos = _splitLines(row['grupos_trabalho']);

        for (var i = 0; i < atividades.length; i++) {
          final atividade = atividades[i];
          if (atividade.isEmpty) continue;

          final lower = atividade.toLowerCase();
          final isFesta = lower.contains('festa') ||
              lower.contains('homenagem') ||
              lower.contains('batismo') ||
              lower.contains('coroação') ||
              lower.contains('coroacao') ||
              lower.contains('aniversário') ||
              lower.contains('aniversario');

          events.add(
            CalendarEvent(
              id: '${row['id']}_$i',
              date: parsedDate,
              diaSemana: diaSemana,
              atividade: atividade,
              nucleo: _at(nucleos, i),
              inicio: _at(inicios, i),
              vibracoes: _at(vibracoes, i),
              responsavel: _at(responsaveis, i),
              gruposTrabalho: _at(grupos, i),
              isFesta: isFesta,
            ),
          );
        }
      }

      events.sort((a, b) => a.date.compareTo(b.date));
    } catch (_) {}

    // 2. Cursos ativos no Supabase viram avisos especiais
    try {
      final courseRows = await _client
          .from('cursos')
          .select('id, titulo, descricao, data_inicio, local, vagas_restantes, ativo')
          .eq('ativo', true)
          .order('data_inicio', ascending: true)
          .limit(5);

      for (final c in courseRows) {
        final dt = AppDateUtils.parseFlexibleDate(c['data_inicio']);
        final vagas = c['vagas_restantes'];
        final local = (c['local'] ?? '').toString().trim();
        final desc = (c['descricao'] ?? '').toString().trim();
        final parts = <String>[
          if (desc.isNotEmpty) desc,
          if (local.isNotEmpty) 'Local: $local',
          if (vagas != null) 'Vagas restantes: $vagas',
        ];
        notices.add(
          HouseNotice(
            id: 'curso_${c['id']}',
            title: (c['titulo'] ?? 'Curso Aberto').toString().trim(),
            message: parts.isEmpty
                ? 'Inscrições abertas pela secretaria.'
                : parts.join(' • '),
            tag: 'Curso',
            accentColor: AppColors.rainbowBlue,
            icon: Icons.school_outlined,
            dateLabel: dt != null ? AppDateUtils.formatDateBr(dt) : null,
          ),
        );
      }
    } catch (_) {}

    // 3. Destaque automático para a próxima Festa do calendário
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcomingFestas = events
        .where((e) => e.isFesta && !e.date.isBefore(today))
        .toList();
    final nextFesta = upcomingFestas.isNotEmpty
        ? upcomingFestas.first
        : events.where((e) => e.isFesta).firstOrNull;

    if (nextFesta != null) {
      notices.insert(
        0,
        HouseNotice(
          id: 'festa_${nextFesta.id}',
          title: 'Destaque: ${nextFesta.atividade}',
          message: [
            if ((nextFesta.vibracoes ?? '').isNotEmpty) nextFesta.vibracoes!,
            if ((nextFesta.nucleo ?? '').isNotEmpty)
              'Núcleo ${nextFesta.nucleo!}',
            if ((nextFesta.inicio ?? '').isNotEmpty)
              'Início às ${nextFesta.inicio!}',
          ].join(' • '),
          tag: 'Festa',
          accentColor: AppColors.rainbowYellow,
          icon: Icons.celebration_outlined,
          dateLabel: AppDateUtils.formatDateBr(nextFesta.date),
        ),
      );
    }

    // 4. Avisos institucionais da Casa
    notices.addAll(const [
      HouseNotice(
        id: 'aviso_cadastro',
        title: 'Mantenha seus dados atualizados',
        message:
            'Verifique seu telefone, endereço e e-mail na aba Perfil para receber os comunicados da secretaria.',
        tag: 'Secretaria',
        accentColor: AppColors.rainbowGreen,
        icon: Icons.campaign_outlined,
      ),
      HouseNotice(
        id: 'aviso_pontualidade',
        title: 'Orientações para os dias de sessão',
        message:
            'Confira no calendário abaixo o núcleo (CCU ou CPO), o horário de início e as vibrações de cada trabalho.',
        tag: 'Aviso da Casa',
        accentColor: AppColors.rainbowLilac,
        icon: Icons.auto_awesome_outlined,
      ),
    ]);

    return HomeFeedData(notices: notices, events: events);
  }

  List<String> _splitLines(dynamic raw) {
    if (raw == null) return const [];
    return raw
        .toString()
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  String? _at(List<String> list, int index) {
    if (list.isEmpty) return null;
    if (index < list.length) return list[index];
    return list.last;
  }
}
