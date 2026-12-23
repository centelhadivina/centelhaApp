import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/utils/cpf_utils.dart';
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

    // 1. Busca segura via RPC `buscar_membro_por_cpf` (funciona mesmo com RLS
    // bloqueando leitura direta de `cadastro` para usuários anônimos)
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
        return CpfLookupResult(
          cadastroId: (row['cadastro_id'] ?? row['id'] ?? '').toString(),
          numeroCadastro: (row['numero_cadastro'] ?? '').toString().trim(),
          nome: (row['nome'] ?? '').toString().trim(),
          cpf: formatted,
          nucleo: row['nucleo']?.toString().trim(),
          existingEmail: row['email']?.toString().trim(),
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
        return CpfLookupResult(
          cadastroId: row['id'].toString(),
          numeroCadastro: (row['CADASTRO'] ?? '').toString().trim(),
          nome: (row['NOME'] ?? '').toString().trim(),
          cpf: (row['CPF'] ?? formatted).toString().trim(),
          nucleo: row['NUCLEO']?.toString().trim(),
          existingEmail: row['E-MAIL']?.toString().trim(),
        );
      }
    } catch (_) {
      // Tenta fallback em `usuarios`
    }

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
          .select('id, numero_cadastro, nome, cpf, nucleo_pertence, email')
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
        );
      }
    } catch (_) {}

    return null;
  }

  Future<SignUpOutcome> signUpWithCpf({
    required CpfLookupResult member,
    required String email,
    required String password,
  }) async {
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
