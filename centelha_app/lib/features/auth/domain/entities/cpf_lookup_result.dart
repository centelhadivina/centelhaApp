class CpfLookupResult {
  const CpfLookupResult({
    required this.cadastroId,
    required this.numeroCadastro,
    required this.nome,
    required this.cpf,
    this.nucleo,
    this.existingEmail,
  });

  final String cadastroId;
  final String numeroCadastro;
  final String nome;
  final String cpf;
  final String? nucleo;
  final String? existingEmail;
}

class SignUpOutcome {
  const SignUpOutcome({required this.requiresEmailConfirmation});

  final bool requiresEmailConfirmation;
}
