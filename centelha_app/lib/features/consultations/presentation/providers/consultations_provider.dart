import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../member/presentation/providers/member_provider.dart';
import '../../data/datasources/consultations_remote_datasource.dart';
import '../../data/repositories/consultations_repository_impl.dart';
import '../../domain/entities/consultation_item.dart';
import '../../domain/repositories/consultations_repository.dart';

final consultationsRemoteDataSourceProvider =
    Provider<ConsultationsRemoteDataSource>((ref) {
  return ConsultationsRemoteDataSource(ref.watch(supabaseClientProvider));
});

final consultationsRepositoryProvider = Provider<ConsultationsRepository>((ref) {
  return ConsultationsRepositoryImpl(
    ref.watch(consultationsRemoteDataSourceProvider),
  );
});

final myConsultationsProvider =
    FutureProvider<List<ConsultationItem>>((ref) async {
  final bundle = await ref.watch(memberBundleProvider.future);
  return ref.watch(consultationsRepositoryProvider).fetchMyConsultations(
        numeroCadastro: bundle.profile.numeroCadastro,
        memberName: bundle.profile.nome,
        mediumId: bundle.mediumId,
      );
});
