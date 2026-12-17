import '../../domain/entities/warnings_summary.dart';
import '../../domain/repositories/warnings_repository.dart';
import '../datasources/warnings_remote_datasource.dart';

class WarningsRepositoryImpl implements WarningsRepository {
  WarningsRepositoryImpl(this._dataSource);

  final WarningsRemoteDataSource _dataSource;

  @override
  Future<WarningsSummary> fetchWarnings({required String numeroCadastro}) {
    return _dataSource.fetchWarnings(numeroCadastro: numeroCadastro);
  }
}
