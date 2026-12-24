import 'package:centelha_app/core/utils/cpf_utils.dart';
import 'package:centelha_app/core/utils/date_utils.dart';
import 'package:centelha_app/core/utils/member_status_utils.dart';
import 'package:centelha_app/core/utils/ribbon_utils.dart';
import 'package:centelha_app/features/scales/domain/entities/scale_swap_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CpfUtils', () {
    test('formats CPF digits properly', () {
      expect(CpfUtils.formatCpf('52998224725'), '529.982.247-25');
    });

    test('validates CPF check digits', () {
      expect(CpfUtils.isValidCpf('52998224725'), isTrue);
      expect(CpfUtils.isValidCpf('111.111.111-11'), isFalse);
      expect(CpfUtils.isValidCpf('529.982.247-00'), isFalse);
    });
  });

  group('AppDateUtils', () {
    test('parses calendario_2026 YY-D-M dates accurately', () {
      final d1 = AppDateUtils.parseCalendar2026Date('26-24-1');
      expect(d1, DateTime(2026, 1, 24));

      final d2 = AppDateUtils.parseCalendar2026Date('26-1-2');
      expect(d2, DateTime(2026, 2, 1));
    });

    test('parses flexible loose ISO and BR dates', () {
      expect(
        AppDateUtils.parseFlexibleDate('2025-12-6 '),
        DateTime(2025, 12, 6),
      );
      expect(
        AppDateUtils.parseFlexibleDate('27/12/1989'),
        DateTime(1989, 12, 27),
      );
    });
  });

  group('RibbonUtils', () {
    test('allows Meus Guias only for Fita Verde and Fita Amarela', () {
      expect(RibbonUtils.canAccessGuides('GRAU VERDE'), isTrue);
      expect(RibbonUtils.canAccessGuides('GRAU AMARELO'), isTrue);
      expect(RibbonUtils.canAccessGuides('Fita Verde'), isTrue);
      expect(RibbonUtils.canAccessGuides('Fita Amarela'), isTrue);

      expect(RibbonUtils.canAccessGuides('GRAU VERMELHO'), isFalse);
      expect(RibbonUtils.canAccessGuides('GRAU CORAL'), isFalse);
      expect(RibbonUtils.canAccessGuides('GRAU AZUL'), isFalse);
      expect(RibbonUtils.canAccessGuides('GRAU ÍNDIGO'), isFalse);
      expect(RibbonUtils.canAccessGuides('GRAU LILÁS'), isFalse);
      expect(RibbonUtils.canAccessGuides(null), isFalse);
    });
  });

  group('MemberStatusUtils', () {
    test('allows only MEMBRO ATIVO and ESTAGIÁRIO', () {
      expect(MemberStatusUtils.isAllowed('MEMBRO ATIVO'), isTrue);
      expect(MemberStatusUtils.isAllowed('Membro Ativo'), isTrue);
      expect(MemberStatusUtils.isAllowed('ATIVO'), isTrue);
      expect(MemberStatusUtils.isAllowed('ESTAGIÁRIO'), isTrue);
      expect(MemberStatusUtils.isAllowed('ESTAGIARIO'), isTrue);
      expect(MemberStatusUtils.isAllowed('EM ESTÁGIO'), isTrue);
      expect(MemberStatusUtils.isAllowed('ESTAGIÁRIO ATIVO'), isTrue);

      expect(MemberStatusUtils.isAllowed('DESLIGADO'), isFalse);
      expect(MemberStatusUtils.isAllowed('DESISTENTE'), isFalse);
      expect(MemberStatusUtils.isAllowed('DESISTÊNCIA ESTÁGIO'), isFalse);
      expect(MemberStatusUtils.isAllowed('ESTAGIÁRIO DESLIGADO'), isFalse);
      expect(MemberStatusUtils.isAllowed('INATIVO'), isFalse);
      expect(MemberStatusUtils.isAllowed('AFASTADO'), isFalse);
      expect(MemberStatusUtils.isAllowed(null), isFalse);
      expect(MemberStatusUtils.isAllowed(''), isFalse);
    });
  });

  group('ScaleSwapRequest', () {
    test('matches requester and substitute ignoring leading zeros', () {
      final swap = ScaleSwapRequest(
        id: '1',
        solicitanteCadastro: '02284',
        solicitanteNome: 'Maria',
        substitutoCadastro: '00412',
        substitutoNome: 'João',
        dataEscala: DateTime(2026, 12, 26),
        status: ScaleSwapStatus.pendente,
      );

      expect(swap.isSentBy('2284'), isTrue);
      expect(swap.isSentBy('02284'), isTrue);
      expect(swap.isReceivedBy('412'), isTrue);
      expect(swap.isReceivedBy('00412'), isTrue);
      expect(swap.isReceivedBy('2284'), isFalse);
    });
  });
}
