import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';

void main() {
  for (final size in const [Size(320, 568), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('Confirm dialog fits $size at text scale $scale', (
        tester,
      ) async {
        bool? result;
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(_host((accepted) => result = accepted));
        await tester.tap(find.byType(TextButton));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final agree = find.text(ConfirmStrings.agree);
        await tester.ensureVisible(agree);
        await tester.tap(agree);
        await tester.pumpAndSettle();
        expect(result, isTrue);
      });
    }
  }
}

Widget _host(ValueChanged<bool> onResult) => MaterialApp(
  home: Builder(
    builder: (context) => TextButton(
      onPressed: () async => onResult(
        await showBaseConfirm(
          context,
          title: ConfirmStrings.writeoffTitle,
          icon: Icons.delete_forever_outlined,
          message: ConfirmStrings.irreversible,
          details: const [
            (ConfirmStrings.product, 'Sữa rửa mặt dịu nhẹ dung tích lớn'),
            (ConfirmStrings.price, '999.999.999.999 đ'),
          ],
          danger: true,
        ),
      ),
      child: const Icon(Icons.open_in_new),
    ),
  ),
);
