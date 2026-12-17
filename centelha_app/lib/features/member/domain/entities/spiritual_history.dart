class SpiritualHistory {
  const SpiritualHistory({
    this.historicoRowId,
    this.dataEntrada,
    this.dataBatismo,
    this.madrinha,
    this.padrinho,
    this.primeiroOrixa,
    this.adjuntoPrimeiroOrixa,
    this.segundoOrixa,
    this.adjuntoSegundoOrixa,
    this.outrosOrixas,
    this.dataJogoOrixa,
    this.grauFita,
    this.diaDesenvolvimento,
    this.grupoTrabalhoEspiritual,
    this.acaoSocial,
    this.grupoTarefa,
    this.nucleo,
    this.funcao,
    this.status,
    this.atividadeEspiritual,
    this.cargoLideranca,
    this.dataCoroacao,
    this.gruposExtrasTrabalho = const [],
    this.gruposExtrasSocial = const [],
    this.gruposExtrasTarefa = const [],
  });

  final String? historicoRowId;
  final DateTime? dataEntrada;
  final DateTime? dataBatismo;
  final String? madrinha;
  final String? padrinho;
  final String? primeiroOrixa;
  final String? adjuntoPrimeiroOrixa;
  final String? segundoOrixa;
  final String? adjuntoSegundoOrixa;
  final String? outrosOrixas;
  final DateTime? dataJogoOrixa;
  final String? grauFita;
  final String? diaDesenvolvimento;
  final String? grupoTrabalhoEspiritual;
  final String? acaoSocial;
  final String? grupoTarefa;
  final String? nucleo;
  final String? funcao;
  final String? status;
  final String? atividadeEspiritual;
  final String? cargoLideranca;
  final DateTime? dataCoroacao;
  final List<String> gruposExtrasTrabalho;
  final List<String> gruposExtrasSocial;
  final List<String> gruposExtrasTarefa;

  String get grupoTrabalhoDisplay {
    final items = <String>{
      if ((grupoTrabalhoEspiritual ?? '').trim().isNotEmpty)
        grupoTrabalhoEspiritual!.trim(),
      ...gruposExtrasTrabalho.where((e) => e.trim().isNotEmpty),
    };
    return items.isEmpty ? 'Não informado' : items.join(' • ');
  }

  String get acaoSocialOuTarefaDisplay {
    final items = <String>{
      if ((acaoSocial ?? '').trim().isNotEmpty) 'Ação Social: ${acaoSocial!.trim()}',
      if ((grupoTarefa ?? '').trim().isNotEmpty) 'Grupo Tarefa: ${grupoTarefa!.trim()}',
      ...gruposExtrasSocial.map((e) => 'Ação Social: $e'),
      ...gruposExtrasTarefa.map((e) => 'Grupo Tarefa: $e'),
    };
    return items.isEmpty ? 'Não informado' : items.join('\n');
  }
}
