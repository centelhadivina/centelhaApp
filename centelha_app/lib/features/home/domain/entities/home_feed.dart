import 'package:flutter/material.dart';

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.date,
    required this.diaSemana,
    required this.atividade,
    this.nucleo,
    this.inicio,
    this.vibracoes,
    this.responsavel,
    this.gruposTrabalho,
    this.isFesta = false,
  });

  final String id;
  final DateTime date;
  final String diaSemana;
  final String atividade;
  final String? nucleo;
  final String? inicio;
  final String? vibracoes;
  final String? responsavel;
  final String? gruposTrabalho;
  final bool isFesta;
}

class HouseNotice {
  const HouseNotice({
    required this.id,
    required this.title,
    required this.message,
    required this.tag,
    required this.accentColor,
    required this.icon,
    this.dateLabel,
  });

  final String id;
  final String title;
  final String message;
  final String tag;
  final Color accentColor;
  final IconData icon;
  final String? dateLabel;
}

class HomeFeedData {
  const HomeFeedData({
    required this.notices,
    required this.events,
  });

  final List<HouseNotice> notices;
  final List<CalendarEvent> events;
}
