import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/utils/date_utils.dart';
import '../../domain/entities/warnings_summary.dart';

class WarningsRemoteDataSource {
  WarningsRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<WarningsSummary> fetchWarnings({
    required String numeroCadastro,
  }) async {
    final warnings = <WarningItem>[];
    final suspensions = <SuspensionItem>[];
    var pontosAno = 0;
    var emSuspensao = false;
    String? situacaoAtual;

    if (numeroCadastro.trim().isEmpty) {
      return const WarningsSummary(
        warnings: [],
        suspensions: [],
        pontosAno: 0,
        emSuspensao: false,
      );
    }

    // 1. Tenta view `advertencias_resumo` (mais completa), com fallback para `advertencias`
    var loadedFromResumo = false;
    try {
      final rows = await _client
          .from('advertencias_resumo')
          .select('*')
          .eq('cadastro', numeroCadastro)
          .order('criado_em', ascending: false);

      loadedFromResumo = true;
      for (final row in rows) {
        final item = _mapWarningRow(row);
        warnings.add(item);

        final pAno = int.tryParse('${row['pontos_ano'] ?? ''}');
        if (pAno != null && pAno > pontosAno) pontosAno = pAno;
        if (row['suspensao'] == true) emSuspensao = true;
        final sit = row['situacao']?.toString().trim();
        if (sit != null && sit.isNotEmpty) situacaoAtual ??= sit;

        if (row['suspensao'] == true ||
            item.tipo.toUpperCase().contains('SUSPENS')) {
          suspensions.add(
            SuspensionItem(
              titulo: item.tipo,
              dataInicio: item.data,
              justificativa: item.motivo,
              status: item.status,
            ),
          );
        }
      }
    } catch (_) {}

    if (!loadedFromResumo) {
      try {
        final rows = await _client
            .from('advertencias')
            .select('*')
            .eq('cadastro', numeroCadastro)
            .order('criado_em', ascending: false);

        final currentYear = DateTime.now().year;
        for (final row in rows) {
          final item = _mapWarningRow(row);
          warnings.add(item);
          if (item.data?.year == currentYear &&
              item.status.toUpperCase() != 'CANCELADA') {
            pontosAno += item.pontos;
          }
          if (item.tipo.toUpperCase().contains('SUSPENS')) {
            emSuspensao = true;
            suspensions.add(
              SuspensionItem(
                titulo: item.tipo,
                dataInicio: item.data,
                justificativa: item.motivo,
                status: item.status,
              ),
            );
          }
        }
      } catch (_) {}
    }

    // 2. Busca suspensões históricas na tabela `membros_historico`
    try {
      final histRows = await _client
          .from('membros_historico')
          .select(
            'primeira_suspensao_de, primeira_suspensao_ate, primeira_suspensao_justificativa, '
            'segunda_suspensao_de, segunda_suspensao_ate, segunda_suspensao_justificativa, '
            'terceira_suspensao_de, terceira_suspensao_ate, terceira_suspensao_justificativa',
          )
          .eq('cadastro', numeroCadastro)
          .limit(1);

      if (histRows.isNotEmpty) {
        final h = histRows.first;
        _collectHistorySuspension(
          suspensions,
          '1ª Suspensão',
          h['primeira_suspensao_de'],
          h['primeira_suspensao_ate'],
          h['primeira_suspensao_justificativa'],
        );
        _collectHistorySuspension(
          suspensions,
          '2ª Suspensão',
          h['segunda_suspensao_de'],
          h['segunda_suspensao_ate'],
          h['segunda_suspensao_justificativa'],
        );
        _collectHistorySuspension(
          suspensions,
          '3ª Suspensão',
          h['terceira_suspensao_de'],
          h['terceira_suspensao_ate'],
          h['terceira_suspensao_justificativa'],
        );

        final now = DateTime.now();
        for (final s in suspensions) {
          if (s.dataInicio != null &&
              s.dataFim != null &&
              !now.isBefore(s.dataInicio!) &&
              !now.isAfter(s.dataFim!)) {
            emSuspensao = true;
          }
        }
      }
    } catch (_) {}

    return WarningsSummary(
      warnings: warnings,
      suspensions: suspensions,
      pontosAno: pontosAno,
      emSuspensao: emSuspensao,
      situacaoAtual: situacaoAtual,
    );
  }

  WarningItem _mapWarningRow(Map<String, dynamic> row) {
    return WarningItem(
      id: (row['id'] ?? '').toString(),
      tipo: (row['tipo'] ?? 'Advertência').toString().trim(),
      pontos: int.tryParse('${row['pontos'] ?? 0}') ?? 0,
      motivo: (row['motivo'] ?? 'Sem motivo registrado').toString().trim(),
      responsavel: (row['responsavel'] ?? 'Diretoria').toString().trim(),
      status: (row['status'] ?? 'Ativa').toString().trim(),
      data: AppDateUtils.parseFlexibleDate(
        row['data_local'] ?? row['criado_em'],
      ),
      situacao: row['situacao']?.toString().trim(),
      isSuspensionFlag: row['suspensao'] == true,
    );
  }

  void _collectHistorySuspension(
    List<SuspensionItem> target,
    String label,
    dynamic deRaw,
    dynamic ateRaw,
    dynamic justRaw,
  ) {
    final de = AppDateUtils.parseFlexibleDate(deRaw);
    final ate = AppDateUtils.parseFlexibleDate(ateRaw);
    final just = justRaw?.toString().trim();
    if (de == null && ate == null && (just == null || just.isEmpty)) return;

    final now = DateTime.now();
    String status = 'Registrada';
    if (de != null && ate != null) {
      if (!now.isBefore(de) && !now.isAfter(ate)) {
        status = 'Em vigor';
      } else if (now.isAfter(ate)) {
        status = 'Cumprida';
      } else {
        status = 'Programada';
      }
    }

    target.add(
      SuspensionItem(
        titulo: label,
        dataInicio: de,
        dataFim: ate,
        justificativa: (just != null && just.isNotEmpty)
            ? just
            : 'Sem justificativa registrada',
        status: status,
      ),
    );
  }
}
