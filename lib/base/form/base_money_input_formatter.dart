import 'package:flutter/services.dart';

class BaseMoneyInputFormatter extends TextInputFormatter {
  const BaseMoneyInputFormatter({this.allowDecimal = true});

  final bool allowDecimal;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return TextEditingValue.empty;
    final cursor = newValue.selection.end.clamp(0, text.length);
    final keptBefore = _countMeaningful(text.substring(0, cursor));
    final formatted = _format(text);
    final offset = _offsetForCount(formatted, keptBefore);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }

  String _format(String input) {
    final clean = _sanitize(input);
    if (clean.isEmpty) return '';
    final comma = clean.indexOf(',');
    final rawWhole = comma == -1 ? clean : clean.substring(0, comma);
    final whole = _trimLeadingZeros(rawWhole);
    final grouped = whole.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    if (comma == -1) return grouped;
    final fraction = clean.substring(comma + 1);
    return '${grouped.isEmpty ? '0' : grouped},$fraction';
  }

  String _sanitize(String input) {
    final buffer = StringBuffer();
    var hasComma = false;
    var decimals = 0;
    for (final code in input.codeUnits) {
      if (code >= 48 && code <= 57) {
        if (hasComma && decimals >= 2) continue;
        buffer.writeCharCode(code);
        if (hasComma) decimals++;
        continue;
      }
      if (allowDecimal && code == 44 && !hasComma) {
        buffer.write(',');
        hasComma = true;
      }
    }
    return buffer.toString();
  }

  String _trimLeadingZeros(String digits) {
    if (digits.length <= 1) return digits;
    final trimmed = digits.replaceFirst(RegExp(r'^0+'), '');
    return trimmed.isEmpty ? '0' : trimmed;
  }

  int _countMeaningful(String slice) {
    var count = 0;
    var hasComma = false;
    for (final code in slice.codeUnits) {
      if (code >= 48 && code <= 57) {
        count++;
      } else if (allowDecimal && code == 44 && !hasComma) {
        count++;
        hasComma = true;
      }
    }
    return count;
  }

  int _offsetForCount(String formatted, int target) {
    if (target <= 0) return 0;
    var seen = 0;
    for (var i = 0; i < formatted.length; i++) {
      final code = formatted.codeUnitAt(i);
      if ((code >= 48 && code <= 57) || code == 44) {
        seen++;
        if (seen == target) return i + 1;
      }
    }
    return formatted.length;
  }
}
