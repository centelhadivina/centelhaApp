class ConsultationItem {
  const ConsultationItem({
    required this.id,
    required this.sourceLabel,
    required this.title,
    this.date,
    this.guideName,
    this.status,
    this.nucleo,
    this.attendantOrConsultant,
    this.rating,
    this.notes,
    this.durationMinutes,
  });

  final String id;
  final String sourceLabel;
  final String title;
  final DateTime? date;
  final String? guideName;
  final String? status;
  final String? nucleo;
  final String? attendantOrConsultant;
  final double? rating;
  final String? notes;
  final int? durationMinutes;
}
