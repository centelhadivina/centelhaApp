import 'package:flutter/services.dart';

class CpfUtils {
  const CpfUtils._();

  static String onlyDigits(String input) {
    return input.replaceAll(RegExp(r'\D'), '');
  }

  static String formatCpf(String input) {
    final digits = onlyDigits(input);
    if (digits.length != 11) return input.trim();
    return '${digits.substring(0, 3)}.${digits.substring(3, 6)}.'
        '${digits.substring(6, 9)}-${digits.substring(9, 11)}';
  }

  static bool isValidCpf(String input) {
    final digits = onlyDigits(input);
    if (digits.length != 11) return false;
    if (RegExp(r'^(\d)\1{10}$').hasMatch(digits)) return false;

    final nums = digits.split('').map(int.parse).toList();

    var sum1 = 0;
    for (var i = 0; i < 9; i++) {
      sum1 += nums[i] * (10 - i);
    }
    var check1 = (sum1 * 10) % 11;
    if (check1 == 10) check1 = 0;
    if (check1 != nums[9]) return false;

    var sum2 = 0;
    for (var i = 0; i < 10; i++) {
      sum2 += nums[i] * (11 - i);
    }
    var check2 = (sum2 * 10) % 11;
    if (check2 == 10) check2 = 0;
    return check2 == nums[10];
  }
}

class CpfInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = CpfUtils.onlyDigits(newValue.text);
    final clipped = digits.length > 11 ? digits.substring(0, 11) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < clipped.length; i++) {
      if (i == 3 || i == 6) buffer.write('.');
      if (i == 9) buffer.write('-');
      buffer.write(clipped[i]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class PhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = CpfUtils.onlyDigits(newValue.text);
    final clipped = digits.length > 11 ? digits.substring(0, 11) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < clipped.length; i++) {
      if (i == 0) buffer.write('(');
      if (i == 2) buffer.write(') ');
      if (clipped.length <= 10 && i == 6) buffer.write('-');
      if (clipped.length > 10 && i == 7) buffer.write('-');
      buffer.write(clipped[i]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class CepInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = CpfUtils.onlyDigits(newValue.text);
    final clipped = digits.length > 8 ? digits.substring(0, 8) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < clipped.length; i++) {
      if (i == 5) buffer.write('-');
      buffer.write(clipped[i]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class DateBrInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = CpfUtils.onlyDigits(newValue.text);
    final clipped = digits.length > 8 ? digits.substring(0, 8) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < clipped.length; i++) {
      if (i == 2 || i == 4) buffer.write('/');
      buffer.write(clipped[i]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
