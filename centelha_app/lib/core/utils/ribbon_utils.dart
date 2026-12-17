import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class RibbonVisual {
  const RibbonVisual({
    required this.label,
    required this.color,
    required this.secondaryColor,
    required this.isGreenOrYellow,
  });

  final String label;
  final Color color;
  final Color secondaryColor;
  final bool isGreenOrYellow;
}

class RibbonUtils {
  const RibbonUtils._();

  static String _normalize(String? value) {
    if (value == null) return '';
    return value
        .trim()
        .toUpperCase()
        .replaceAll('Á', 'A')
        .replaceAll('À', 'A')
        .replaceAll('Ã', 'A')
        .replaceAll('Â', 'A')
        .replaceAll('É', 'E')
        .replaceAll('Ê', 'E')
        .replaceAll('Í', 'I')
        .replaceAll('Ó', 'O')
        .replaceAll('Ô', 'O')
        .replaceAll('Õ', 'O')
        .replaceAll('Ú', 'U')
        .replaceAll('Ç', 'C');
  }

  /// Regra de negócio: tela "Meus Guias" é habilitada somente para médiuns
  /// de Fita Verde (Grau Verde) ou Fita Amarela (Grau Amarelo).
  static bool canAccessGuides(String? ribbonOrClassificacao) {
    final norm = _normalize(ribbonOrClassificacao);
    if (norm.isEmpty) return false;
    return norm.contains('VERDE') ||
        norm.contains('AMAREL') ||
        norm.contains('AMAR');
  }

  static RibbonVisual resolve(String? rawValue) {
    final norm = _normalize(rawValue);
    if (norm.contains('VERMELH') || norm.contains('VERM')) {
      return const RibbonVisual(
        label: 'Fita Vermelha • Grau Vermelho',
        color: AppColors.rainbowRed,
        secondaryColor: Color(0xFFFF758F),
        isGreenOrYellow: false,
      );
    }
    if (norm.contains('CORAL') || norm.contains('LARANJ')) {
      return const RibbonVisual(
        label: 'Fita Coral • Grau Coral',
        color: AppColors.rainbowCoral,
        secondaryColor: Color(0xFFFFB085),
        isGreenOrYellow: false,
      );
    }
    if (norm.contains('AMAREL') || norm.contains('AMAR')) {
      return const RibbonVisual(
        label: 'Fita Amarela • Grau Amarelo',
        color: AppColors.rainbowYellow,
        secondaryColor: Color(0xFFFFE599),
        isGreenOrYellow: true,
      );
    }
    if (norm.contains('VERDE')) {
      return const RibbonVisual(
        label: 'Fita Verde • Grau Verde',
        color: AppColors.rainbowGreen,
        secondaryColor: Color(0xFF6FFFE9),
        isGreenOrYellow: true,
      );
    }
    if (norm.contains('AZUL')) {
      return const RibbonVisual(
        label: 'Fita Azul • Grau Azul',
        color: AppColors.rainbowBlue,
        secondaryColor: Color(0xFF7CB7FF),
        isGreenOrYellow: false,
      );
    }
    if (norm.contains('INDIGO')) {
      return const RibbonVisual(
        label: 'Fita Índigo • Grau Índigo',
        color: AppColors.rainbowIndigo,
        secondaryColor: Color(0xFF9F9BFF),
        isGreenOrYellow: false,
      );
    }
    if (norm.contains('LILAS') || norm.contains('VIOLET')) {
      return const RibbonVisual(
        label: 'Fita Lilás • Grau Lilás',
        color: AppColors.rainbowLilac,
        secondaryColor: Color(0xFFE0AAFF),
        isGreenOrYellow: false,
      );
    }

    final clean = (rawValue ?? '').trim();
    return RibbonVisual(
      label: clean.isEmpty || clean == '(SEM CLASSIF.)'
          ? 'Grau não informado'
          : clean,
      color: AppColors.rainbowBlue,
      secondaryColor: AppColors.rainbowLilac,
      isGreenOrYellow: false,
    );
  }
}
