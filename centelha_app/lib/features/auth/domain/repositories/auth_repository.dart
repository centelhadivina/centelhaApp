import 'package:supabase_flutter/supabase_flutter.dart';

import '../entities/cpf_lookup_result.dart';

abstract class AuthRepository {
  Stream<User?> authStateChanges();
  User? get currentUser;

  Future<void> signIn({
    required String email,
    required String password,
  });

  Future<void> sendPasswordReset(String email);

  Future<CpfLookupResult?> findMemberByCpf(String cpf);

  Future<SignUpOutcome> signUpWithCpf({
    required CpfLookupResult member,
    required String email,
    required String password,
  });

  Future<void> signOut();
}
