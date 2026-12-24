import '../../domain/entities/scale_entry.dart';
import '../../domain/entities/scale_swap_request.dart';
import '../../domain/repositories/scales_repository.dart';
import '../datasources/scales_remote_datasource.dart';

class ScalesRepositoryImpl implements ScalesRepository {
  ScalesRepositoryImpl(this._dataSource);

  final ScalesRemoteDataSource _dataSource;

  @override
  Future<List<ScaleEntry>> fetchMyScales(String numeroCadastro) {
    return _dataSource.fetchMyScales(numeroCadastro);
  }

  @override
  Future<List<ScaleEntry>> fetchGeneralScales() {
    return _dataSource.fetchGeneralScales();
  }

  @override
  Future<List<MediumOption>> searchMediumsForSwap(String query) {
    return _dataSource.searchMediumsForSwap(query);
  }

  @override
  Future<List<ScaleSwapRequest>> fetchMySwapRequests() {
    return _dataSource.fetchMySwapRequests();
  }

  @override
  Future<void> createSwapRequest({
    required DateTime dataEscala,
    required MediumOption substituto,
    String? observacao,
  }) {
    return _dataSource.createSwapRequest(
      dataEscala: dataEscala,
      substituto: substituto,
      observacao: observacao,
    );
  }

  @override
  Future<void> respondSwapRequest({
    required String swapId,
    required bool accept,
    String? rejectReason,
  }) {
    return _dataSource.respondSwapRequest(
      swapId: swapId,
      accept: accept,
      rejectReason: rejectReason,
    );
  }
}
