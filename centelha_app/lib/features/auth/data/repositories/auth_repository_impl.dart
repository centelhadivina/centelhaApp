import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/cpf_lookup_result.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._dataSource);

  final AuthRemoteDataSource _dataSource;

  @override
  Stream<User?> authStateChanges() => _dataSource.authStateChanges();

  @override
  User? get currentUser => _dataSource.currentUser;

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) {
    return _dataSource.signIn(email: email, password: password);
  }

  @override
  Future<void> sendPasswordReset(String email) {
    return _dataSource.sendPasswordReset(email);
  }

  @override
  Future<CpfLookupResult?> findMemberByCpf(String cpf) {
    return _dataSource.findMemberByCpf(cpf);
  }

  @override
  Future<SignUpOutcome> signUpWithCpf({
    required CpfLookupResult member,
    required String email,
    required String password,
  }) {
    return _dataSource.signUpWithCpf(
      member: member,
      email: email,
      password: password,
    );
  }

  @override
  Future<void> signOut() => _dataSource.signOut();
}
