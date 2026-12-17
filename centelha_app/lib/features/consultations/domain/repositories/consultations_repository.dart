import '../entities/consultation_item.dart';

abstract class ConsultationsRepository {
  Future<List<ConsultationItem>> fetchMyConsultations({
    required String numeroCadastro,
    required String memberName,
    String? mediumId,
  });
}
