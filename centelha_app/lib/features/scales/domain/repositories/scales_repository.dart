import '../entities/scale_entry.dart';
import '../entities/scale_swap_request.dart';

abstract class ScalesRepository {
  Future<List<ScaleEntry>> fetchMyScales(String numeroCadastro);

  Future<List<ScaleEntry>> fetchGeneralScales();

  Future<List<MediumOption>> searchMediumsForSwap(String query);

  Future<List<ScaleSwapRequest>> fetchMySwapRequests();

  Future<void> createSwapRequest({
    required DateTime dataEscala,
    required MediumOption substituto,
    String? observacao,
  });

  Future<void> respondSwapRequest({
    required String swapId,
    required bool accept,
    String? rejectReason,
  });
}
