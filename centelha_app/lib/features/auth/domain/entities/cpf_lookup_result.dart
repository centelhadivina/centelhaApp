import '../../../../core/utils/member_status_utils.dart';

class CpfLookupResult {
  const CpfLookupResult({
    required this.cadastroId,
    required this.numeroCadastro,
    required this.nome,
    required this.cpf,
    this.nucleo,
    this.existingEmail,
    this.status,
  });

  final String cadastroId;
  final String numeroCadastro;
  final String nome;
  final String cpf;
  final String? nucleo;
  final String? existingEmail;
  final String? status;

  bool get isStatusAllowed => MemberStatusUtils.isAllowed(status);
}

class SignUpOutcome {
  const SignUpOutcome({required this.requiresEmailConfirmation});

  final bool requiresEmailConfirmation;
}
