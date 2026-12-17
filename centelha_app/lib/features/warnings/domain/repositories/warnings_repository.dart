import '../entities/warnings_summary.dart';

abstract class WarningsRepository {
  Future<WarningsSummary> fetchWarnings({required String numeroCadastro});
}
