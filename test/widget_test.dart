import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_mart_flutter/main.dart';

void main() {
  testWidgets('Login route, validation and password visibility', _testLogin);
}

Future<void> _testLogin(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(327, 622);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(const MyApp());
  await tester.tap(find.text('sang man login'));
  await tester.pumpAndSettle();

  expect(find.text('Chào bạn!'), findsOneWidget);
  expect(find.byType(Image), findsOneWidget);
  await tester.tap(find.text('Đăng nhập'));
  await tester.pumpAndSettle();
  expect(find.text('Vui lòng nhập tên đăng nhập.'), findsOneWidget);
  expect(find.text('Vui lòng nhập mật khẩu.'), findsOneWidget);

  final fields = find.byType(EditableText);
  await tester.enterText(fields.first, 'nhanvien');
  await tester.enterText(fields.last, 'matkhau');
  expect(tester.widget<EditableText>(fields.last).obscureText, isTrue);
  await tester.tap(find.byTooltip('Hiện mật khẩu'));
  await tester.pumpAndSettle();
  expect(tester.widget<EditableText>(fields.last).obscureText, isFalse);

  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  expect(find.text('Tính năng đăng nhập chưa được kết nối.'), findsOneWidget);
  expect(tester.takeException(), isNull);
}
