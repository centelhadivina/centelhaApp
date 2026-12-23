import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/datasources/member_remote_datasource.dart';
import '../../data/repositories/member_repository_impl.dart';
import '../../domain/entities/guide_entry.dart';
import '../../domain/entities/member_bundle.dart';
import '../../domain/entities/member_profile.dart';
import '../../domain/repositories/member_repository.dart';

final memberRemoteDataSourceProvider = Provider<MemberRemoteDataSource>((ref) {
  return MemberRemoteDataSource(ref.watch(supabaseClientProvider));
});

final memberRepositoryProvider = Provider<MemberRepository>((ref) {
  return MemberRepositoryImpl(ref.watch(memberRemoteDataSourceProvider));
});

final memberBundleProvider = FutureProvider<MemberBundle>((ref) async {
  // Recarrega automaticamente quando o usuário autenticado muda
  final authUser = ref.watch(authStateProvider).valueOrNull;
  if (authUser == null) {
    throw Exception('Sessão não iniciada.');
  }
  return ref.watch(memberRepositoryProvider).fetchCurrentMemberBundle();
});

class MemberActionController extends StateNotifier<AsyncValue<void>> {
  MemberActionController(this._ref) : super(const AsyncData(null));

  final Ref _ref;

  Future<bool> saveProfile(MemberProfile updated) async {
    state = const AsyncLoading();
    try {
      await _ref.read(memberRepositoryProvider).updatePersonalProfile(updated);
      final _ = await _ref.refresh(memberBundleProvider.future);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<String?> uploadPhoto({
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    state = const AsyncLoading();
    try {
      final url = await _ref.read(memberRepositoryProvider).uploadProfilePhoto(
            bytes: bytes,
            fileExtension: fileExtension,
          );
      _ref.invalidate(memberBundleProvider);
      state = const AsyncData(null);
      return url;
    } catch (e, st) {
      state = AsyncError(e, st);
      return null;
    }
  }

  Future<bool> saveGuideName({
    required MemberBundle bundle,
    required GuideEntry guide,
    required String newGuideName,
  }) async {
    state = const AsyncLoading();
    try {
      await _ref.read(memberRepositoryProvider).updateGuideName(
            bundle: bundle,
            guide: guide,
            newGuideName: newGuideName,
          );
      final _ = await _ref.refresh(memberBundleProvider.future);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

final memberActionControllerProvider =
    StateNotifierProvider<MemberActionController, AsyncValue<void>>((ref) {
  return MemberActionController(ref);
});
