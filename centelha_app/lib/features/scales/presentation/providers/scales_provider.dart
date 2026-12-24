import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../member/presentation/providers/member_provider.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../data/datasources/scales_remote_datasource.dart';
import '../../data/repositories/scales_repository_impl.dart';
import '../../domain/entities/scale_entry.dart';
import '../../domain/entities/scale_swap_request.dart';
import '../../domain/repositories/scales_repository.dart';

final scalesRemoteDataSourceProvider = Provider<ScalesRemoteDataSource>((ref) {
  return ScalesRemoteDataSource(ref.watch(supabaseClientProvider));
});

final scalesRepositoryProvider = Provider<ScalesRepository>((ref) {
  return ScalesRepositoryImpl(ref.watch(scalesRemoteDataSourceProvider));
});

final myScalesProvider = FutureProvider<List<ScaleEntry>>((ref) async {
  final bundle = await ref.watch(memberBundleProvider.future);
  return ref
      .watch(scalesRepositoryProvider)
      .fetchMyScales(bundle.profile.numeroCadastro);
});

final generalScalesProvider = FutureProvider<List<ScaleEntry>>((ref) {
  return ref.watch(scalesRepositoryProvider).fetchGeneralScales();
});

final mySwapRequestsProvider = FutureProvider<List<ScaleSwapRequest>>((ref) {
  return ref.watch(scalesRepositoryProvider).fetchMySwapRequests();
});

/// Lista apenas as solicitações pendentes recebidas pelo médium logado
/// (usada para badge e card de Aceitar/Rejeitar em Notificações e Status).
final pendingReceivedSwapsProvider =
    Provider<List<ScaleSwapRequest>>((ref) {
  final myCad =
      ref.watch(memberBundleProvider).valueOrNull?.profile.numeroCadastro ?? '';
  final all = ref.watch(mySwapRequestsProvider).valueOrNull ?? const [];
  if (myCad.isEmpty) return const [];
  return all
      .where((r) => r.status == ScaleSwapStatus.pendente && r.isReceivedBy(myCad))
      .toList(growable: false);
});

class ScaleSwapController extends StateNotifier<AsyncValue<void>> {
  ScaleSwapController(this._ref) : super(const AsyncData(null));

  final Ref _ref;

  Future<bool> sendSwapRequest({
    required DateTime dataEscala,
    required MediumOption substituto,
    String? observacao,
  }) async {
    state = const AsyncLoading();
    try {
      await _ref.read(scalesRepositoryProvider).createSwapRequest(
            dataEscala: dataEscala,
            substituto: substituto,
            observacao: observacao,
          );
      _ref.invalidate(mySwapRequestsProvider);
      _ref.invalidate(appNotificationsListProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<bool> respondSwap({
    required String swapId,
    required bool accept,
    String? rejectReason,
  }) async {
    state = const AsyncLoading();
    try {
      await _ref.read(scalesRepositoryProvider).respondSwapRequest(
            swapId: swapId,
            accept: accept,
            rejectReason: rejectReason,
          );
      _ref.invalidate(mySwapRequestsProvider);
      _ref.invalidate(appNotificationsListProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

final scaleSwapControllerProvider =
    StateNotifierProvider<ScaleSwapController, AsyncValue<void>>((ref) {
  return ScaleSwapController(ref);
});
