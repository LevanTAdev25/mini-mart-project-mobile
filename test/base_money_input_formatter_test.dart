import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';

void main() {
  const formatter = BaseMoneyInputFormatter();

  TextEditingValue apply(String text, {int? offset}) =>
      formatter.formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: offset ?? text.length),
        ),
      );

  test('formats thousands with dots and preserves cursor', () {
    final result = apply('10000');
    expect(result.text, '10.000');
    expect(result.selection.baseOffset, 6);

    final million = apply('1250000');
    expect(million.text, '1.250.000');
    expect(million.selection.baseOffset, 9);

    final midCursor = apply('12000', offset: 2);
    expect(midCursor.text, '12.000');
    expect(midCursor.selection.baseOffset, 2);
  });

  test('supports up to 2 decimal digits after comma and strips letters', () {
    expect(apply('15000,509').text, '15.000,50');
    expect(apply('abc10000đ').text, '10.000');
    expect(apply('001000').text, '1.000');
    expect(apply('0,5').text, '0,5');
  });

  test('disables comma when allowDecimal is false', () {
    const integerOnly = BaseMoneyInputFormatter(allowDecimal: false);
    final result = integerOnly.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: '2000,50',
        selection: TextSelection.collapsed(offset: 7),
      ),
    );
    expect(result.text, '200.050');
  });
}
