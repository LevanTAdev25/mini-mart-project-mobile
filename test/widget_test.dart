import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lottie/lottie.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/view/dashboard.dart';
import 'package:mini_mart_flutter/features/login/controller/login_controller.dart';
import 'package:mini_mart_flutter/features/login/model/login_response.dart';
import 'package:mini_mart_flutter/features/login/view/login_page.dart';
import 'package:mini_mart_flutter/features/splash/controller/splash_controller.dart';
import 'package:mini_mart_flutter/main.dart';

void main() {
  testWidgets('Login route, validation and password visibility', _testLogin);
  test('Hive restores the saved login and user', _testSession);
}

Future<void> _testLogin(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(327, 622);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  final auth = _TestAuthService();
  Get.put<AuthService>(auth);
  addTearDown(() => Get.reset());
  final dio = BaseApi().dio;
  final original = dio.httpClientAdapter;
  final adapter = _LoginAdapter();
  dio.httpClientAdapter = adapter;
  addTearDown(() => dio.httpClientAdapter = original);
  await _finishSplash(tester);

  expect(find.text(StringValue.loginWelcome), findsOneWidget);
  expect(
    tester.widget<LoginPage>(find.byType(LoginPage)),
    isA<BaseGetWidget<LoginController>>(),
  );
  expect(find.byType(BaseWidget), findsOneWidget);
  expect(find.byType(LottieBuilder), findsOneWidget);
  await tester.tap(find.widgetWithText(FilledButton, StringValue.loginButton));
  await tester.pump();
  expect(find.text(StringValue.loginUsernameRequired), findsOneWidget);
  expect(find.text(StringValue.loginPasswordRequired), findsOneWidget);

  expect(adapter.calls, 0);
  await _submitLogin(tester, auth, adapter);
}

Future<void> _submitLogin(
  WidgetTester tester,
  _TestAuthService auth,
  _LoginAdapter adapter,
) async {
  final fields = find.byType(EditableText);
  await tester.enterText(fields.first, 'nhanvien');
  await tester.enterText(fields.last, 'matkhau');
  expect(tester.widget<EditableText>(fields.last).obscureText, isTrue);
  final toggle = find.byTooltip(StringValue.loginShowPassword);
  await tester.pump(const Duration(milliseconds: 350));
  await tester.ensureVisible(toggle);
  await tester.pump();
  await tester.tap(toggle);
  await tester.pump();
  expect(tester.widget<EditableText>(fields.last).obscureText, isFalse);

  await tester.tap(find.widgetWithText(FilledButton, StringValue.loginButton));
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump();
  expect(find.text(StringValue.loginInvalidCredentials), findsOneWidget);
  expect(find.byType(DashboardPage), findsNothing);
  expect(auth.saved, isNull);

  await tester.showKeyboard(fields.last);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await _finishTransition(tester);
  expect(adapter.calls, 2);
  expect(auth.saved?.user?.id, 1);
  expect(find.byType(DashboardPage), findsOneWidget);
  expect(find.byType(LoginPage), findsNothing);
  expect(tester.takeException(), isNull);
}

Future<void> _finishSplash(WidgetTester tester) async {
  await tester.pumpWidget(const MyApp());
  final progress = find.byType(LinearProgressIndicator);
  expect(tester.widget<LinearProgressIndicator>(progress).value, 0);

  final halfDuration = SplashController.progressDuration ~/ 2;
  await tester.pump();
  await tester.pump(halfDuration);
  expect(
    tester.widget<LinearProgressIndicator>(progress).value,
    closeTo(0.5, 0.01),
  );
  expect(find.byType(LoginPage), findsNothing);

  await tester.pump(halfDuration);
  await tester.pump(const Duration(milliseconds: 16));
  await _finishTransition(tester);
  expect(progress, findsNothing);
}

class _TestAuthService extends AuthService {
  LoginResponse? saved;

  @override
  Future<void> saveSession(LoginResponse session) async {
    saved = session;
  }
}

class _LoginAdapter implements HttpClientAdapter {
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    expect(options.uri.path, StringValue.apiLoginPath);
    expect(options.method, 'POST');
    expect(options.headers.containsKey('Authorization'), isFalse);
    expect(options.data, {'username': 'nhanvien', 'password': 'matkhau'});
    calls++;
    return ResponseBody.fromString(
      calls == 1 ? '{}' : _sessionJson,
      calls == 1 ? 401 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _sessionJson =
    '{"accessToken":"test-access","refreshToken":"test-refresh",'
    '"user":{"id":1,"role":"MANAGER"}}';

Future<void> _testSession() async {
  final directory = await Directory.systemTemp.createTemp('mini_mart_session_');
  addTearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });
  Hive.init(directory.path);
  Hive.registerAdapter(LoginResponseAdapter());
  Hive.registerAdapter(UserAdapter());
  final auth = await AuthService().init();
  expect(auth.isLoggedIn, isFalse);
  await auth.saveSession(
    LoginResponse(
      accessToken: 'test-access',
      refreshToken: 'test-refresh',
      user: User(id: 1, role: 'MANAGER'),
    ),
  );
  await Hive.close();
  final restored = await AuthService().init();
  expect(restored.isLoggedIn, isTrue);
  expect(restored.getToken()?.user?.role, 'MANAGER');
  expect(restored.getToken()?.refreshToken, 'test-refresh');
}

Future<void> _finishTransition(WidgetTester tester) async {
  // The login illustration loops, so only advance the route animation.
  for (var frame = 0; frame < 12; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}
