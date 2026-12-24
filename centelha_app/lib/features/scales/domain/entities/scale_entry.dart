class ScaleEntry {
  const ScaleEntry({
    required this.id,
    required this.dataEscala,
    required this.atividade,
    required this.numeroCadastro,
    required this.nomeMembro,
    this.nucleo,
    this.horario,
    this.funcao,
    this.observacoes,
  });

  final String id;
  final DateTime dataEscala;
  final String atividade;
  final String numeroCadastro;
  final String nomeMembro;
  final String? nucleo;
  final String? horario;
  final String? funcao;
  final String? observacoes;
}
