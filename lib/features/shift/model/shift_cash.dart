abstract final class ShiftCash {
  static const _minorUnits = 100;
  static const _maximum = 999999999999999;
  static const quickAmounts = [0, 10000000, 20000000];
  static const defaultOpening = 10000000;
  static bool isValidAmount(int amount) => amount >= 0 && amount <= _maximum;
  static final _input = RegExp(r'^(\d+|\d{1,3}(?:\.\d{3})+)(?:,(\d{1,2}))?$');
  static final _keyboardDecimal = RegExp(r'^(\d+)\.(\d{1,2})$');
  static final _decimal = RegExp(r'^(-?)(\d+)(?:\.(\d{1,2}))?$');
  static final _groups = RegExp(r'\B(?=(\d{3})+(?!\d))');

  static int? parseInput(String text) {
    final cleaned = text.trim();
    final match =
        _input.firstMatch(cleaned) ?? _keyboardDecimal.firstMatch(cleaned);
    if (match == null) return null;
    final amount = _parts(match[1]!.replaceAll('.', ''), match[2]);
    return amount != null && amount <= _maximum ? amount : null;
  }

  static int fromJson(Object? value) {
    final match = _decimal.firstMatch(value.toString());
    if (match == null) throw const FormatException();
    final amount = _parts(match[2]!, match[3]);
    if (amount == null || amount > _maximum) throw const FormatException();
    return match[1]!.isEmpty ? amount : -amount;
  }

  static int? _parts(String whole, String? fraction) {
    final units = int.tryParse(whole);
    if (units == null || units > _maximum ~/ _minorUnits) return null;
    final cents = int.parse((fraction ?? '').padRight(2, '0'));
    return units * _minorUnits + cents;
  }

  static num toJson(int amount) =>
      amount % _minorUnits == 0 ? amount ~/ _minorUnits : amount / _minorUnits;

  static String format(int amount) {
    final absolute = amount.abs();
    final whole = (absolute ~/ _minorUnits).toString().replaceAll(_groups, '.');
    final cents = absolute % _minorUnits;
    final sign = amount < 0 ? '−' : '';
    if (cents == 0) return '$sign$whole';
    return '$sign$whole,${cents.toString().padLeft(2, '0')}';
  }
}
