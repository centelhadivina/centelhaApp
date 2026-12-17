import 'package:flutter/material.dart';

class GuideEntry {
  const GuideEntry({
    required this.columnKey,
    required this.falangeName,
    required this.guideName,
    required this.accentColor,
    required this.icon,
    this.guideTableId,
    this.phalanxId,
  });

  /// Coluna em `membros_historico` / `dados_mediunicos` (ex.: `nome_pv`, `nome_cab`)
  /// ou `custom` quando vier apenas da tabela `guides`.
  final String columnKey;
  final String falangeName;
  final String guideName;
  final Color accentColor;
  final IconData icon;
  final String? guideTableId;
  final String? phalanxId;

  bool get isDefined {
    final clean = guideName.trim().toUpperCase();
    return clean.isNotEmpty && clean != 'A CONFIRMAR' && clean != '-';
  }

  GuideEntry copyWith({String? guideName}) {
    return GuideEntry(
      columnKey: columnKey,
      falangeName: falangeName,
      guideName: guideName ?? this.guideName,
      accentColor: accentColor,
      icon: icon,
      guideTableId: guideTableId,
      phalanxId: phalanxId,
    );
  }
}
