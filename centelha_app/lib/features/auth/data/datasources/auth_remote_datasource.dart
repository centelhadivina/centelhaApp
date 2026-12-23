import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/utils/cpf_utils.dart';
import '../../../../core/utils/member_status_utils.dart';
import '../../domain/entities/cpf_lookup_result.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._client);

  final SupabaseClient _client;

  Stream<User?> authStateChanges() {
    return _client.auth.onAuthStateChange.map((event) => event.session?.user);
  }

  User? get currentUser => _client.auth.currentUser;

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException catch (e) {
      throw Exception(_mapAuthError(e.message));
    }

    // Regra de negócio: somente MEMBRO ATIVO e ESTAGIÁRIO podem logar no app
    final check = await _verifyAuthenticatedMemberStatus();
    if (!check.allowed) {
      await _client.auth.signOut();
      throw Exception(MemberStatusUtils.deniedMessage(check.status));
    }
  }

  Future<({bool allowed, String? status})> _verifyAuthenticatedMemberStatus() async {
    // 1. Tenta RPC autoritativa no Postgres
    try {
      final rpcRes = await _client.rpc('verificar_status_acesso_app');
      Map<String, dynamic>? row;
      if (rpcRes is List && rpcRes.isNotEmpty && rpcRes.first is Map) {
        row = Map<String, dynamic>.from(rpcRes.first as Map);
      } else if (rpcRes is Map && rpcRes.isNotEmpty) {
        row = Map<String, dynamic>.from(rpcRes);
      }
      if (row != null) {
        final status = row['status']?.toString().trim();
        final allowed = row['permitido'] == true ||
            MemberStatusUtils.isAllowed(status);
        return (allowed: allowed, status: status);
      }
    } catch (_) {}

    // 2. Fallback consultando diretamente `membros_historico` / `usuarios`
    try {
      final user = _client.auth.currentUser;
      final metadata = user?.userMetadata ?? <String, dynamic>{};
      String? numeroCadastro = metadata['numero_cadastro']?.toString().trim();

      if (numeroCadastro == null || numeroCadastro.isEmpty) {
        try {
          final rpcCad = await _client.rpc('get_my_numero_cadastro');
          numeroCadastro = rpcCad?.toString().trim();
        } catch (_) {}
      }
      if (numeroCadastro == null || numeroCadastro.isEmpty) {
        try {
          final rpcCad = await _client.rpc('get_user_numero_cadastro');
          numeroCadastro = rpcCad?.toString().trim();
        } catch (_) {}
      }

      if (numeroCadastro != null && numeroCadastro.isNotEmpty) {
        final variants = _cadastroVariants(numeroCadastro);
        final histRows = await _client
            .from('membros_historico')
            .select('status')
            .inFilter('cadastro', variants)
            .order('updated_at', ascending: false)
            .limit(1);
        if (histRows.isNotEmpty) {
          final status = histRows.first['status']?.toString().trim();
          return (
            allowed: MemberStatusUtils.isAllowed(status),
            status: status,
          );
        }

        final userRows = await _client
            .from('usuarios')
            .select('status_atual')
            .inFilter('numero_cadastro', variants)
            .limit(1);
        if (userRows.isNotEmpty) {
          final status = userRows.first['status_atual']?.toString().trim();
          return (
            allowed: MemberStatusUtils.isAllowed(status),
            status: status,
          );
        }
      }
    } catch (_) {}

    return (allowed: false, status: null);
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (e) {
      throw Exception(_mapAuthError(e.message));
    }
  }

  Future<CpfLookupResult?> findMemberByCpf(String rawCpf) async {
    final digits = CpfUtils.onlyDigits(rawCpf);
    if (digits.length != 11) return null;
    final formatted = CpfUtils.formatCpf(digits);
    final noLeadingZeros = digits.replaceFirst(RegExp(r'^0+'), '');

    // 1. Busca segura via RPC `buscar_membro_por_cpf` (já retorna também o `status`)
    try {
      final rpcRes = await _client.rpc(
        'buscar_membro_por_cpf',
        params: {'p_cpf': digits},
      );
      Map<String, dynamic>? row;
      if (rpcRes is List && rpcRes.isNotEmpty && rpcRes.first is Map) {
        row = Map<String, dynamic>.from(rpcRes.first as Map);
      } else if (rpcRes is Map && rpcRes.isNotEmpty) {
        row = Map<String, dynamic>.from(rpcRes);
      }
      if (row != null && (row['nome'] ?? '').toString().trim().isNotEmpty) {
        final numCad = (row['numero_cadastro'] ?? '').toString().trim();
        var status = row['status']?.toString().trim();
        if (status == null || status.isEmpty) {
          status = await _lookupStatusFallback(numCad);
        }
        return CpfLookupResult(
          cadastroId: (row['cadastro_id'] ?? row['id'] ?? '').toString(),
          numeroCadastro: numCad,
          nome: (row['nome'] ?? '').toString().trim(),
          cpf: formatted,
          nucleo: row['nucleo']?.toString().trim(),
          existingEmail: row['email']?.toString().trim(),
          status: status,
        );
      }
    } catch (_) {
      // Continua para fallback direto nas tabelas caso a RPC ainda não exista
    }

    // 2. Fallback direto na tabela `cadastro` (trata espaços extras e zeros à esquerda)
    try {
      final filters = <String>[
        'CPF.eq.$formatted',
        'CPF.eq.$digits',
        'CPF.ilike.%$formatted%',
        'CPF.ilike.%$digits%',
        if (noLeadingZeros.isNotEmpty && noLeadingZeros != digits)
          'CPF.eq.$noLeadingZeros',
      ].join(',');

      final rows = await _client
          .from('cadastro')
          .select('id, CADASTRO, NOME, CPF, NUCLEO, "E-MAIL"')
          .or(filters)
          .limit(1);

      if (rows.isNotEmpty) {
        final row = rows.first;
        final numCad = (row['CADASTRO'] ?? '').toString().trim();
        final status = await _lookupStatusFallback(numCad);
        return CpfLookupResult(
          cadastroId: row['id'].toString(),
          numeroCadastro: numCad,
          nome: (row['NOME'] ?? '').toString().trim(),
          cpf: (row['CPF'] ?? formatted).toString().trim(),
          nucleo: row['NUCLEO']?.toString().trim(),
          existingEmail: row['E-MAIL']?.toString().trim(),
          status: status,
        );
      }
    } catch (_) {}

    // 3. Fallback na tabela `usuarios`
    try {
      final filters = <String>[
        'cpf.eq.$formatted',
        'cpf.eq.$digits',
        'cpf.ilike.%$formatted%',
        'cpf.ilike.%$digits%',
        if (noLeadingZeros.isNotEmpty && noLeadingZeros != digits)
          'cpf.eq.$noLeadingZeros',
      ].join(',');

      final rows = await _client
          .from('usuarios')
          .select(
            'id, numero_cadastro, nome, cpf, nucleo_pertence, email, status_atual',
          )
          .or(filters)
          .limit(1);

      if (rows.isNotEmpty) {
        final row = rows.first;
        return CpfLookupResult(
          cadastroId: row['id'].toString(),
          numeroCadastro: (row['numero_cadastro'] ?? '').toString().trim(),
          nome: (row['nome'] ?? '').toString().trim(),
          cpf: (row['cpf'] ?? formatted).toString().trim(),
          nucleo: row['nucleo_pertence']?.toString().trim(),
          existingEmail: row['email']?.toString().trim(),
          status: row['status_atual']?.toString().trim(),
        );
      }
    } catch (_) {}

    return null;
  }

  Future<String?> _lookupStatusFallback(String numeroCadastro) async {
    final variants = _cadastroVariants(numeroCadastro);
    if (variants.isEmpty) return null;

    try {
      final hist = await _client
          .from('membros_historico')
          .select('status')
          .inFilter('cadastro', variants)
          .order('updated_at', ascending: false)
          .limit(1);
      if (hist.isNotEmpty) {
        final s = hist.first['status']?.toString().trim();
        if (s != null && s.isNotEmpty) return s;
      }
    } catch (_) {}

    try {
      final usr = await _client
          .from('usuarios')
          .select('status_atual')
          .inFilter('numero_cadastro', variants)
          .limit(1);
      if (usr.isNotEmpty) {
        final s = usr.first['status_atual']?.toString().trim();
        if (s != null && s.isNotEmpty) return s;
      }
    } catch (_) {}

    return null;
  }

  Future<SignUpOutcome> signUpWithCpf({
    required CpfLookupResult member,
    required String email,
    required String password,
  }) async {
    if (!member.isStatusAllowed) {
      throw Exception(MemberStatusUtils.deniedMessage(member.status));
    }

    final cleanEmail = email.trim().toLowerCase();
    try {
      final response = await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {
          'origem_conta': 'app_centelha',
          'numero_cadastro': member.numeroCadastro,
          'cadastro_id': member.cadastroId,
          'nome': member.nome,
          'cpf': CpfUtils.formatCpf(member.cpf),
          if (member.nucleo != null && member.nucleo!.isNotEmpty)
            'nucleo': member.nucleo,
        },
      );

      final user = response.user;
      if (user == null) {
        throw Exception('Não foi possível criar o acesso. Tente novamente.');
      }

      // Nunca grava em `usuarios_sistema` (exclusivo da Cláudia) nem força
      // upsert em `profiles` (gerenciado pelo trigger do sistema de consultas).
      if (response.session != null) {
        final cpfDigits = CpfUtils.onlyDigits(member.cpf);
        try {
          await _client.rpc(
            'vincular_usuario_app',
            params: {'p_cpf': cpfDigits},
          );
        } catch (_) {
          try {
            await _client
                .from('cadastro')
                .update({'E-MAIL': cleanEmail})
                .eq('id', member.cadastroId);
          } catch (_) {}

          try {
            await _client.from('app_usuarios').insert({
              'user_id': user.id,
              'cadastro_id': member.cadastroId,
              'numero_cadastro': member.numeroCadastro,
            });
          } catch (_) {}
        }
      }

      return SignUpOutcome(
        requiresEmailConfirmation: response.session == null,
      );
    } on AuthException catch (e) {
      throw Exception(_mapAuthError(e.message));
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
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

  String _mapAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'E-mail ou senha incorretos.';
    }
    if (lower.contains('user already registered') ||
        lower.contains('already been registered')) {
      return 'Este e-mail já possui conta (inclusive se você já tem login na Cláudia). Volte e entre na tela de Login com seu e-mail e senha.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Confirme seu e-mail antes de fazer login (verifique sua caixa de entrada).';
    }
    if (lower.contains('password should be at least')) {
      return 'A senha precisa ter no mínimo 6 caracteres.';
    }
    if (lower.contains('rate limit')) {
      return 'Muitas tentativas seguidas. Aguarde alguns instantes e tente novamente.';
    }
    return message;
  }
}
