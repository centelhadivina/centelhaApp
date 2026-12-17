import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../member/presentation/providers/member_provider.dart';
import '../../data/datasources/warnings_remote_datasource.dart';
import '../../data/repositories/warnings_repository_impl.dart';
import '../../domain/entities/warnings_summary.dart';
import '../../domain/repositories/warnings_repository.dart';

final warningsRemoteDataSourceProvider = Provider<WarningsRemoteDataSource>((ref) {
  return WarningsRemoteDataSource(ref.watch(supabaseClientProvider));
});

final warningsRepositoryProvider = Provider<WarningsRepository>((ref) {
  return WarningsRepositoryImpl(ref.watch(warningsRemoteDataSourceProvider));
});

final warningsSummaryProvider = FutureProvider<WarningsSummary>((ref) async {
  final bundle = await ref.watch(memberBundleProvider.future);
  return ref
      .watch(warningsRepositoryProvider)
      .fetchWarnings(numeroCadastro: bundle.profile.numeroCadastro);
});
