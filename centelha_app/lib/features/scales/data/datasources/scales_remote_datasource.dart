import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/push_config.dart';
import '../../../../core/utils/cpf_utils.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/entities/scale_entry.dart';
import '../../domain/entities/scale_swap_request.dart';

class ScalesRemoteDataSource {
  ScalesRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<List<ScaleEntry>> fetchMyScales(String numeroCadastro) async {
    final variants = _cadastroVariants(numeroCadastro);
    if (variants.isEmpty) return const [];

    try {
      final rows = await _client
          .from('escalas')
          .select('*')
          .inFilter('numero_cadastro', variants)
          .order('data_escala', ascending: true);

      return rows.map(_mapScaleRow).whereType<ScaleEntry>().toList();
    } on PostgrestException catch (e) {
      if (e.code == '42P01' || e.code == 'PGRST205') return const [];
      rethrow;
    }
  }

  Future<List<ScaleEntry>> fetchGeneralScales() async {
    try {
      final rows = await _client
          .from('escalas')
          .select('*')
          .order('data_escala', ascending: true)
          .limit(200);

      return rows.map(_mapScaleRow).whereType<ScaleEntry>().toList();
    } on PostgrestException catch (e) {
      if (e.code == '42P01' || e.code == 'PGRST205') return const [];
      rethrow;
    }
  }

  Future<List<MediumOption>> searchMediumsForSwap(String query) async {
    final clean = query.trim();

    try {
      final rpcRes = await _client.rpc(
        'buscar_mediuns_troca_escala',
        params: {'p_termo': clean},
      );
      if (rpcRes is List) {
        return rpcRes
            .whereType<Map>()
            .map((raw) {
              final r = Map<String, dynamic>.from(raw);
              return MediumOption(
                numeroCadastro: (r['numero_cadastro'] ?? '').toString().trim(),
                nome: (r['nome'] ?? '').toString().trim(),
                nucleo: _nonEmpty(r['nucleo']),
                diaSessao: _nonEmpty(r['dia_sessao']),
              );
            })
            .where((m) => m.nome.isNotEmpty && m.numeroCadastro.isNotEmpty)
            .toList();
      }
    } catch (_) {}

    return const [];
  }

  Future<List<ScaleSwapRequest>> fetchMySwapRequests() async {
    try {
      final rows = await _client
          .from('trocas_escala')
          .select('*')
          .order('created_at', ascending: false)
          .limit(60);

      return rows.map(_mapSwapRow).whereType<ScaleSwapRequest>().toList();
    } on PostgrestException catch (e) {
      if (e.code == '42P01' || e.code == 'PGRST205') return const [];
      rethrow;
    }
  }

  Future<void> createSwapRequest({
    required DateTime dataEscala,
    required MediumOption substituto,
    String? observacao,
  }) async {
    try {
      final res = await _client.rpc(
        'criar_solicitacao_troca_escala',
        params: {
          'p_data_escala': AppDateUtils.formatDateIso(dataEscala),
          'p_substituto_cadastro': substituto.numeroCadastro,
          'p_substituto_nome': substituto.nome,
          if ((observacao ?? '').trim().isNotEmpty)
            'p_observacao': observacao!.trim(),
        },
      );

      final swapId = res is Map ? res['id']?.toString() : null;
      if (swapId != null && swapId.isNotEmpty) {
        await _dispatchSwapWebPush(swapId);
      }
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST202' || e.code == '42883') {
        throw Exception(
          'Execute o script supabase/scales_and_swaps.sql no Supabase para habilitar trocas de escala.',
        );
      }
      throw Exception(e.message);
    }
  }

  Future<void> respondSwapRequest({
    required String swapId,
    required bool accept,
    String? rejectReason,
  }) async {
    try {
      await _client.rpc(
        'responder_solicitacao_troca_escala',
        params: {
          'p_troca_id': swapId,
          'p_acao': accept ? 'aceita' : 'rejeitada',
          if (!accept && (rejectReason ?? '').trim().isNotEmpty)
            'p_motivo': rejectReason!.trim(),
        },
      );

      await _dispatchSwapWebPush(swapId);
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }

  Future<void> _dispatchSwapWebPush(String swapId) async {
    try {
      await _client.functions.invoke(
        PushConfig.sendPushFunctionName,
        body: {
          'target_type': 'scale_swap',
          'swap_id': swapId,
        },
      );
    } catch (_) {
      // A notificação in-app já foi gravada no banco pela RPC;
      // se o Web Push ainda não estiver atualizado na Edge Function, não falha o fluxo.
    }
  }

  ScaleEntry? _mapScaleRow(Map<String, dynamic> row) {
    final dt = AppDateUtils.parseFlexibleDate(row['data_escala']);
    if (dt == null) return null;
    return ScaleEntry(
      id: (row['id'] ?? '').toString(),
      dataEscala: dt,
      atividade: (row['atividade'] ?? 'Escala').toString().trim(),
      numeroCadastro: (row['numero_cadastro'] ?? '').toString().trim(),
      nomeMembro: (row['nome_membro'] ?? '').toString().trim(),
      nucleo: _nonEmpty(row['nucleo']),
      horario: _nonEmpty(row['horario']),
      funcao: _nonEmpty(row['funcao']),
      observacoes: _nonEmpty(row['observacoes']),
    );
  }

  ScaleSwapRequest? _mapSwapRow(Map<String, dynamic> row) {
    final dt = AppDateUtils.parseFlexibleDate(row['data_escala']);
    if (dt == null) return null;
    return ScaleSwapRequest(
      id: (row['id'] ?? '').toString(),
      solicitanteCadastro: (row['solicitante_cadastro'] ?? '').toString().trim(),
      solicitanteNome: (row['solicitante_nome'] ?? '').toString().trim(),
      substitutoCadastro: (row['substituto_cadastro'] ?? '').toString().trim(),
      substitutoNome: (row['substituto_nome'] ?? '').toString().trim(),
      dataEscala: dt,
      status: ScaleSwapStatus.fromRaw(row['status']?.toString()),
      nucleo: _nonEmpty(row['nucleo']),
      observacao: _nonEmpty(row['observacao']),
      motivoRejeicao: _nonEmpty(row['motivo_rejeicao']),
      respondidoEm: AppDateUtils.parseFlexibleDate(row['respondido_em']),
      createdAt: AppDateUtils.parseFlexibleDate(row['created_at']),
    );
  }

  List<String> _cadastroVariants(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) return const [];
    final digits = CpfUtils.onlyDigits(clean);
    final trimmed = digits.replaceFirst(RegExp(r'^0+'), '');
    return <String>{
      clean,
      if (digits.isNotEmpty) digits,
      if (trimmed.isNotEmpty) trimmed,
      if (trimmed.isNotEmpty && trimmed.length < 5) trimmed.padLeft(5, '0'),
    }.toList();
  }

  String? _nonEmpty(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty || s.toLowerCase() == 'null' ? null : s;
  }
}
