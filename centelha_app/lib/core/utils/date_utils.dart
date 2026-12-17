import 'package:intl/intl.dart';

class AppDateUtils {
  const AppDateUtils._();

  static final DateFormat _brDate = DateFormat('dd/MM/yyyy');
  static final DateFormat _isoDate = DateFormat('yyyy-MM-dd');
  static final DateFormat _brDateTime = DateFormat('dd/MM/yyyy HH:mm');

  /// Faz parse flexível de datas vindas do Supabase:
  /// - ISO (`2025-12-06`, `2025-12-6 `, `2025-12-06T10:00:00Z`)
  /// - Brasileiro (`06/12/2025`, `6/12/2025`)
  static DateTime? parseFlexibleDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    final value = raw.toString().trim();
    if (value.isEmpty) return null;

    final direct = DateTime.tryParse(value);
    if (direct != null) return direct;

    // YYYY-M-D ou YYYY-MM-DD com dígito único
    final isoMatch = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(value);
    if (isoMatch != null) {
      final year = int.tryParse(isoMatch.group(1)!);
      final month = int.tryParse(isoMatch.group(2)!);
      final day = int.tryParse(isoMatch.group(3)!);
      if (year != null && month != null && day != null) {
        return _safeDate(year, month, day);
      }
    }

    // DD/MM/YYYY ou D/M/YYYY
    final brMatch = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{2,4})$').firstMatch(value);
    if (brMatch != null) {
      final day = int.tryParse(brMatch.group(1)!);
      final month = int.tryParse(brMatch.group(2)!);
      var year = int.tryParse(brMatch.group(3)!);
      if (year != null && year < 100) year += 2000;
      if (year != null && month != null && day != null) {
        return _safeDate(year, month, day);
      }
    }

    return null;
  }

  /// Faz parse do campo `calendario_2026.data`, cujo formato no banco é `YY-D-M`
  /// (ex.: `26-24-1` => 24/01/2026, `26-1-2` => 01/02/2026).
  static DateTime? parseCalendar2026Date(String? raw) {
    if (raw == null) return null;
    final value = raw.trim();
    if (value.isEmpty) return null;

    final parts = value.split('-');
    if (parts.length == 3 && parts[0].length == 2) {
      final yy = int.tryParse(parts[0]);
      final day = int.tryParse(parts[1]);
      final month = int.tryParse(parts[2]);
      if (yy != null && day != null && month != null) {
        return _safeDate(2000 + yy, month, day);
      }
    }

    return parseFlexibleDate(value);
  }

  static DateTime? _safeDate(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final dt = DateTime(year, month, day);
    if (dt.year == year && dt.month == month && dt.day == day) {
      return dt;
    }
    return null;
  }

  static String formatDateBr(DateTime? date, {String empty = 'Não informado'}) {
    if (date == null) return empty;
    return _brDate.format(date);
  }

  static String formatDateIso(DateTime date) {
    return _isoDate.format(date);
  }

  static String formatDateTimeBr(DateTime? date, {String empty = '—'}) {
    if (date == null) return empty;
    return _brDateTime.format(date.toLocal());
  }

  static String formatMonthShort(DateTime date) {
    const months = [
      'JAN',
      'FEV',
      'MAR',
      'ABR',
      'MAI',
      'JUN',
      'JUL',
      'AGO',
      'SET',
      'OUT',
      'NOV',
      'DEZ',
    ];
    return months[date.month - 1];
  }
}
