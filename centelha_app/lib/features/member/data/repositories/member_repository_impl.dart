import 'dart:typed_data';

import '../../domain/entities/guide_entry.dart';
import '../../domain/entities/member_bundle.dart';
import '../../domain/entities/member_profile.dart';
import '../../domain/repositories/member_repository.dart';
import '../datasources/member_remote_datasource.dart';

class MemberRepositoryImpl implements MemberRepository {
  MemberRepositoryImpl(this._dataSource);

  final MemberRemoteDataSource _dataSource;

  @override
  Future<MemberBundle> fetchCurrentMemberBundle() {
    return _dataSource.fetchCurrentMemberBundle();
  }

  @override
  Future<MemberProfile> updatePersonalProfile(MemberProfile updated) {
    return _dataSource.updatePersonalProfile(updated);
  }

  @override
  Future<String> uploadProfilePhoto({
    required Uint8List bytes,
    required String fileExtension,
  }) {
    return _dataSource.uploadProfilePhoto(
      bytes: bytes,
      fileExtension: fileExtension,
    );
  }

  @override
  Future<void> updateGuideName({
    required MemberBundle bundle,
    required GuideEntry guide,
    required String newGuideName,
  }) {
    return _dataSource.updateGuideName(
      bundle: bundle,
      guide: guide,
      newGuideName: newGuideName,
    );
  }
}
