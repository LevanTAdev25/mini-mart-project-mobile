import 'package:mini_mart_flutter/const/product_strings.dart';

abstract final class ProductInput {
  static const maxMoney = 9999999999999.99;
  static final _digitsOnly = RegExp(r'^\d+$');
  static final _moneyPattern = RegExp(r'^\d+(?:[.,]\d{1,2})?$');
  static final _groupedMoney = RegExp(r'^\d{1,3}(?:\.\d{3})+(?:,\d{1,2})?$');

  static String? requiredText(String? value) =>
      value == null || value.trim().isEmpty ? ProductStrings.required : null;

  static String? unitName(String? value) {
    final error = requiredText(value);
    if (error != null) return error;
    if (_digitsOnly.hasMatch(value!.trim())) {
      return ProductStrings.unitNameNumericError;
    }
    return null;
  }

  static String? threshold(String? text) {
    final value = int.tryParse(text?.trim() ?? '');
    return value == null || value < 0 ? ProductStrings.thresholdError : null;
  }

  static String? positiveInt(String? value) {
    final number = int.tryParse(value?.trim() ?? '');
    return number == null || number < 1 ? ProductStrings.positiveInteger : null;
  }

  static num? parseMoney(String? value) {
    final input = value?.trim() ?? '';
    final digits = _groupedMoney.hasMatch(input)
        ? input.replaceAll('.', '')
        : input;
    if (!_moneyPattern.hasMatch(digits)) return null;
    final amount = num.tryParse(digits.replaceAll(',', '.'));
    if (amount == null || amount > maxMoney) return null;
    return amount;
  }

  static String? money(String? value) =>
      parseMoney(value) == null ? ProductStrings.invalidMoney : null;

  static String? batchCode(String? value) {
    final error = requiredText(value);
    if (error != null) return error;
    return value!.trim().runes.length > 50 ? ProductStrings.batchLimit : null;
  }

  static String? optionalText(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static bool validExpiry(DateTime? expiry, DateTime now) {
    if (expiry == null) return true;
    final vn = now.toUtc().add(const Duration(hours: 7));
    return DateTime.utc(
      expiry.year,
      expiry.month,
      expiry.day,
    ).isAfter(DateTime.utc(vn.year, vn.month, vn.day));
  }

  static String apiDate(DateTime date) =>
      date.toIso8601String().split('T').first;

  static String displayDate(DateTime date) =>
      apiDate(date).split('-').reversed.join('/');

  static String displayMoney(String price) {
    final parts = price.split('.');
    final whole = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    if (parts.length == 1 || num.tryParse(parts.last) == 0) return whole;
    return '$whole,${parts.last}';
  }
}
