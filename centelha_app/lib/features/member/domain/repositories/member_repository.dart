import 'dart:typed_data';

import '../entities/guide_entry.dart';
import '../entities/member_bundle.dart';
import '../entities/member_profile.dart';

abstract class MemberRepository {
  Future<MemberBundle> fetchCurrentMemberBundle();

  Future<MemberProfile> updatePersonalProfile(MemberProfile updated);

  Future<String> uploadProfilePhoto({
    required Uint8List bytes,
    required String fileExtension,
  });

  Future<void> updateGuideName({
    required MemberBundle bundle,
    required GuideEntry guide,
    required String newGuideName,
  });
}
