class WarningItem {
  const WarningItem({
    required this.id,
    required this.tipo,
    required this.pontos,
    required this.motivo,
    required this.responsavel,
    required this.status,
    this.data,
    this.situacao,
    this.isSuspensionFlag = false,
  });

  final String id;
  final String tipo;
  final int pontos;
  final String motivo;
  final String responsavel;
  final String status;
  final DateTime? data;
  final String? situacao;
  final bool isSuspensionFlag;
}

class SuspensionItem {
  const SuspensionItem({
    required this.titulo,
    this.dataInicio,
    this.dataFim,
    this.justificativa,
    this.status,
  });

  final String titulo;
  final DateTime? dataInicio;
  final DateTime? dataFim;
  final String? justificativa;
  final String? status;
}

class WarningsSummary {
  const WarningsSummary({
    required this.warnings,
    required this.suspensions,
    required this.pontosAno,
    required this.emSuspensao,
    this.situacaoAtual,
  });

  final List<WarningItem> warnings;
  final List<SuspensionItem> suspensions;
  final int pontosAno;
  final bool emSuspensao;
  final String? situacaoAtual;

  bool get isEmpty => warnings.isEmpty && suspensions.isEmpty;
}
