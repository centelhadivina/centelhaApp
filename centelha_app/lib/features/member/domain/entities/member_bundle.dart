import '../../../../core/utils/member_status_utils.dart';
import '../../../../core/utils/ribbon_utils.dart';
import 'guide_entry.dart';
import 'member_profile.dart';
import 'spiritual_history.dart';

class MemberBundle {
  const MemberBundle({
    required this.profile,
    required this.history,
    required this.guides,
    this.mediumId,
  });

  final MemberProfile profile;
  final SpiritualHistory history;
  final List<GuideEntry> guides;
  final String? mediumId;

  /// Regra: tela "Meus Guias" aparece apenas para médiuns de Fita Verde ou Amarela.
  bool get canAccessGuides => RibbonUtils.canAccessGuides(history.grauFita);

  /// Regra: somente MEMBRO ATIVO e ESTAGIÁRIO podem permanecer com acesso ao app.
  bool get isStatusAllowed => MemberStatusUtils.isAllowed(history.status);
}
