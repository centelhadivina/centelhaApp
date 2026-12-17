import '../../domain/entities/consultation_item.dart';
import '../../domain/repositories/consultations_repository.dart';
import '../datasources/consultations_remote_datasource.dart';

class ConsultationsRepositoryImpl implements ConsultationsRepository {
  ConsultationsRepositoryImpl(this._dataSource);

  final ConsultationsRemoteDataSource _dataSource;

  @override
  Future<List<ConsultationItem>> fetchMyConsultations({
    required String numeroCadastro,
    required String memberName,
    String? mediumId,
  }) {
    return _dataSource.fetchMyConsultations(
      numeroCadastro: numeroCadastro,
      memberName: memberName,
      mediumId: mediumId,
    );
  }
}
