import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/utils/date_utils.dart';
import '../../domain/entities/consultation_item.dart';

class ConsultationsRemoteDataSource {
  ConsultationsRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<List<ConsultationItem>> fetchMyConsultations({
    required String numeroCadastro,
    required String memberName,
    String? mediumId,
  }) async {
    final items = <ConsultationItem>[];

    // 1. Tabela `consultas` (consultas recebidas / registradas por numero_cadastro)
    if (numeroCadastro.trim().isNotEmpty) {
      try {
        final rows = await _client
            .from('consultas')
            .select('*')
            .eq('cadastro_consulente', numeroCadastro)
            .order('data_consulta', ascending: false);

        for (final r in rows) {
          items.add(
            ConsultationItem(
              id: 'c_${r['id']}',
              sourceLabel: 'Consulta',
              title: _nonEmpty(r['tipo_consulta']) ??
                  'Consulta #${r['numero_consulta'] ?? ''}'.trim(),
              date: AppDateUtils.parseFlexibleDate(
                r['data_consulta'] ?? r['created_at'],
              ),
              attendantOrConsultant: _nonEmpty(r['atendente']),
              notes: _nonEmpty(r['descricao']),
              status: 'Registrada',
            ),
          );
        }
      } catch (_) {}

      // 2. Tabela `nota_consultas` (consultas por guia com avaliação)
      try {
        final rows = await _client
            .from('nota_consultas')
            .select('*')
            .eq('membro_id', numeroCadastro)
            .order('data', ascending: false);

        for (final r in rows) {
          final nota = double.tryParse('${r['nota'] ?? ''}');
          items.add(
            ConsultationItem(
              id: 'n_${r['id']}',
              sourceLabel: 'Atendimento',
              title: _nonEmpty(r['nome_guia']) ?? 'Consulta Espiritual',
              date: AppDateUtils.parseFlexibleDate(r['data'] ?? r['created_at']),
              guideName: _nonEmpty(r['nome_guia']),
              rating: nota,
              notes: _nonEmpty(r['observacoes']),
              status: 'Concluída',
            ),
          );
        }
      } catch (_) {}
    }

    // 3. Tabela `consultations` (atendimentos em sessão ligados ao medium_id ou nome)
    try {
      List<dynamic> rows = const [];
      if ((mediumId ?? '').isNotEmpty) {
        rows = await _client
            .from('consultations')
            .select('*')
            .eq('medium_id', mediumId!)
            .order('created_at', ascending: false)
            .limit(50);
      } else if (memberName.trim().isNotEmpty && memberName != 'Médium') {
        rows = await _client
            .from('consultations')
            .select('*')
            .ilike('medium_name', memberName.trim())
            .order('created_at', ascending: false)
            .limit(50);
      }

      for (final raw in rows) {
        final r = Map<String, dynamic>.from(raw as Map);
        final rating = double.tryParse('${r['rating'] ?? ''}');
        final duration = int.tryParse(
          '${r['service_minutes'] ?? r['duration_minutes'] ?? ''}',
        );
        items.add(
          ConsultationItem(
            id: 's_${r['id']}',
            sourceLabel: 'Sessão',
            title: _nonEmpty(r['guide_name']) ?? 'Atendimento de Sessão',
            date: AppDateUtils.parseFlexibleDate(
              r['started_at'] ?? r['created_at'],
            ),
            guideName: _nonEmpty(r['guide_name']),
            attendantOrConsultant: _nonEmpty(r['consultant_name']),
            nucleo: _nonEmpty(r['nucleo_id']),
            status: _translateStatus(_nonEmpty(r['status'])),
            rating: rating,
            notes: _nonEmpty(r['feedback']),
            durationMinutes: duration,
          ),
        );
      }
    } catch (_) {}

    items.sort((a, b) {
      final da = a.date ?? DateTime.fromMillisecondsSinceEpoch(0);
      final db = b.date ?? DateTime.fromMillisecondsSinceEpoch(0);
      return db.compareTo(da);
    });

    return items;
  }

  String? _translateStatus(String? status) {
    if (status == null) return null;
    switch (status.toLowerCase()) {
      case 'finished':
      case 'completed':
      case 'done':
        return 'Concluída';
      case 'in_progress':
      case 'started':
        return 'Em andamento';
      case 'waiting':
      case 'queued':
      case 'open':
        return 'Na fila';
      case 'cancelled':
      case 'canceled':
        return 'Cancelada';
      default:
        return status;
    }
  }

  String? _nonEmpty(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty || s.toLowerCase() == 'null' ? null : s;
  }
}
