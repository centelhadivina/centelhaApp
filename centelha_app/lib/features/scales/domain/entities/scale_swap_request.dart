import '../../../../core/utils/cpf_utils.dart';

class MediumOption {
  const MediumOption({
    required this.numeroCadastro,
    required this.nome,
    this.nucleo,
    this.diaSessao,
  });

  final String numeroCadastro;
  final String nome;
  final String? nucleo;
  final String? diaSessao;

  String get subtitle {
    final parts = <String>[
      if (numeroCadastro.isNotEmpty) 'Cad. $numeroCadastro',
      if ((nucleo ?? '').isNotEmpty) nucleo!,
      if ((diaSessao ?? '').isNotEmpty) diaSessao!,
    ];
    return parts.join(' • ');
  }
}

enum ScaleSwapStatus {
  pendente,
  aceita,
  rejeitada,
  cancelada;

  static ScaleSwapStatus fromRaw(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'aceita':
        return ScaleSwapStatus.aceita;
      case 'rejeitada':
        return ScaleSwapStatus.rejeitada;
      case 'cancelada':
        return ScaleSwapStatus.cancelada;
      default:
        return ScaleSwapStatus.pendente;
    }
  }

  String get label {
    switch (this) {
      case ScaleSwapStatus.pendente:
        return 'Pendente';
      case ScaleSwapStatus.aceita:
        return 'Aceita';
      case ScaleSwapStatus.rejeitada:
        return 'Rejeitada';
      case ScaleSwapStatus.cancelada:
        return 'Cancelada';
    }
  }
}

class ScaleSwapRequest {
  const ScaleSwapRequest({
    required this.id,
    required this.solicitanteCadastro,
    required this.solicitanteNome,
    required this.substitutoCadastro,
    required this.substitutoNome,
    required this.dataEscala,
    required this.status,
    this.nucleo,
    this.observacao,
    this.motivoRejeicao,
    this.respondidoEm,
    this.createdAt,
  });

  final String id;
  final String solicitanteCadastro;
  final String solicitanteNome;
  final String substitutoCadastro;
  final String substitutoNome;
  final DateTime dataEscala;
  final ScaleSwapStatus status;
  final String? nucleo;
  final String? observacao;
  final String? motivoRejeicao;
  final DateTime? respondidoEm;
  final DateTime? createdAt;

  static String _norm(String raw) {
    final digits = CpfUtils.onlyDigits(raw);
    if (digits.isEmpty) return raw.trim().toLowerCase();
    final trimmed = digits.replaceFirst(RegExp(r'^0+'), '');
    return trimmed.isEmpty ? '0' : trimmed;
  }

  bool isReceivedBy(String myNumeroCadastro) {
    if (myNumeroCadastro.trim().isEmpty) return false;
    return _norm(substitutoCadastro) == _norm(myNumeroCadastro);
  }

  bool isSentBy(String myNumeroCadastro) {
    if (myNumeroCadastro.trim().isEmpty) return false;
    return _norm(solicitanteCadastro) == _norm(myNumeroCadastro);
  }
}
