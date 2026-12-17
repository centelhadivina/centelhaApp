class MemberProfile {
  const MemberProfile({
    this.cadastroRowId,
    required this.numeroCadastro,
    required this.nome,
    this.cpf,
    this.email,
    this.dataNascimento,
    this.telefone,
    this.celular,
    this.rua,
    this.numero,
    this.complemento,
    this.bairro,
    this.cep,
    this.cidade,
    this.estado,
    this.nucleo,
    this.photoUrl,
  });

  final String? cadastroRowId;
  final String numeroCadastro;
  final String nome;
  final String? cpf;
  final String? email;
  final DateTime? dataNascimento;
  final String? telefone;
  final String? celular;
  final String? rua;
  final String? numero;
  final String? complemento;
  final String? bairro;
  final String? cep;
  final String? cidade;
  final String? estado;
  final String? nucleo;
  final String? photoUrl;

  String get bestPhone {
    if ((celular ?? '').trim().isNotEmpty) return celular!.trim();
    if ((telefone ?? '').trim().isNotEmpty) return telefone!.trim();
    return '';
  }

  String get formattedAddress {
    final parts = <String>[];
    if ((rua ?? '').trim().isNotEmpty) {
      final numStr = (numero ?? '').trim();
      parts.add(numStr.isNotEmpty ? '${rua!.trim()}, $numStr' : rua!.trim());
    }
    if ((complemento ?? '').trim().isNotEmpty) {
      parts.add(complemento!.trim());
    }
    if ((bairro ?? '').trim().isNotEmpty) {
      parts.add(bairro!.trim());
    }
    final cityState = [
      if ((cidade ?? '').trim().isNotEmpty) cidade!.trim(),
      if ((estado ?? '').trim().isNotEmpty) estado!.trim().toUpperCase(),
    ].join(' - ');
    if (cityState.isNotEmpty) parts.add(cityState);
    if ((cep ?? '').trim().isNotEmpty) parts.add('CEP ${cep!.trim()}');
    return parts.isEmpty ? 'Não informado' : parts.join('\n');
  }

  MemberProfile copyWith({
    String? cadastroRowId,
    String? numeroCadastro,
    String? nome,
    String? cpf,
    String? email,
    DateTime? dataNascimento,
    String? telefone,
    String? celular,
    String? rua,
    String? numero,
    String? complemento,
    String? bairro,
    String? cep,
    String? cidade,
    String? estado,
    String? nucleo,
    String? photoUrl,
  }) {
    return MemberProfile(
      cadastroRowId: cadastroRowId ?? this.cadastroRowId,
      numeroCadastro: numeroCadastro ?? this.numeroCadastro,
      nome: nome ?? this.nome,
      cpf: cpf ?? this.cpf,
      email: email ?? this.email,
      dataNascimento: dataNascimento ?? this.dataNascimento,
      telefone: telefone ?? this.telefone,
      celular: celular ?? this.celular,
      rua: rua ?? this.rua,
      numero: numero ?? this.numero,
      complemento: complemento ?? this.complemento,
      bairro: bairro ?? this.bairro,
      cep: cep ?? this.cep,
      cidade: cidade ?? this.cidade,
      estado: estado ?? this.estado,
      nucleo: nucleo ?? this.nucleo,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}
