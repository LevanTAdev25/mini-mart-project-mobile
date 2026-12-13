import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lottie/lottie.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/routes/app_routes.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/view/dashboard.dart';
import 'package:mini_mart_flutter/features/login/controller/login_controller.dart';
import 'package:mini_mart_flutter/features/login/model/login_response.dart';
import 'package:mini_mart_flutter/features/login/view/login_page.dart';
import 'package:mini_mart_flutter/features/splash/controller/splash_controller.dart';
import 'package:mini_mart_flutter/main.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

void main() {
  testWidgets('Login route, validation and password visibility', _testLogin);
  testWidgets(
    'Base app bar keeps a long title within a narrow layout',
    _testBaseAppBar,
  );
  test('Hive restores the saved login and user', _testSession);
  testWidgets('Account menu shows the user and signs out', _testAccountMenu);
  testWidgets('Cashier sees sales and shifts, with no import', _testCashier);
  testWidgets('Admin sees reports and accounts without loading a shift', (
    tester,
  ) async {
    final adapter = await _openDashboard(tester, 'ADMIN');
    expect(find.text(StringValue.dashboardReportCard), findsOneWidget);
    expect(find.text(StringValue.dashboardReports), findsNWidgets(2));
    expect(find.text(StringValue.dashboardAccounts), findsOneWidget);
    expect(find.text(StringValue.dashboardImport), findsOneWidget);
    expect(find.text(StringValue.dashboardSales), findsNothing);
    expect(find.text(StringValue.dashboardShifts), findsNothing);
    expect(adapter.shiftCalls, 0);
  });
  for (final role in [null, 'OTHER']) {
    testWidgets('Role $role only sees the overview', (tester) async {
      final adapter = await _openDashboard(tester, role);
      expect(find.text(StringValue.dashboardTitle), findsOneWidget);
      expect(find.text(StringValue.dashboardShortcuts), findsNothing);
      expect(find.text(StringValue.dashboardCatalog), findsNothing);
      expect(adapter.shiftCalls, 0);
    });
  }
}

Future<void> _testBaseAppBar(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(220, 440);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  Widget page({required bool showLogo}) => MaterialApp(
    home: BaseWidget(
      appBar: BaseAppBar(
        title: StringValue.loginDescription,
        showLogo: showLogo,
        leading: const BackButton(),
        actions: const [CloseButton()],
      ),
      body: const SizedBox.shrink(),
    ),
  );

  await tester.pumpWidget(page(showLogo: true));
  final label = tester.widget<Text>(find.text(StringValue.loginDescription));
  expect(label.maxLines, 1);
  expect(label.overflow, TextOverflow.ellipsis);
  expect(find.byType(BackButton), findsOneWidget);
  expect(find.byType(CloseButton), findsOneWidget);
  expect(find.byTooltip(StringValue.accountMenu), findsOneWidget);
  final logo = tester.widget<Image>(find.byType(Image));
  expect(logo.image, const AssetImage(StringIcon.appLogo));
  expect(tester.takeException(), isNull);

  await tester.pumpWidget(page(showLogo: false));
  expect(find.byType(Image), findsNothing);
  expect(find.text(StringValue.loginDescription), findsOneWidget);
  expect(tester.takeException(), isNull);
}

Future<void> _testAccountMenu(WidgetTester tester) async {
  await _openDashboard(tester, 'ADMIN');

  await tester.tap(find.byTooltip(StringValue.accountMenu));
  await tester.pumpAndSettle();
  expect(find.text(StringValue.accountLogout), findsOneWidget);
  await tester.tap(find.text(StringValue.accountInfo));
  await tester.pumpAndSettle();
  expect(find.byType(AlertDialog), findsOneWidget);
  expect(find.text('${StringValue.accountUserId}: 1'), findsOneWidget);
  expect(find.text('${StringValue.accountRole}: ADMIN'), findsOneWidget);
  await tester.tap(find.text(StringValue.accountClose));
  await tester.pumpAndSettle();

  await tester.tap(find.byTooltip(StringValue.accountMenu));
  await tester.pumpAndSettle();
  await tester.tap(find.text(StringValue.accountLogout));
  await _finishTransition(tester);

  expect(Get.find<AuthService>().getToken(), isNull);
  expect(Get.find<AuthService>().isLoggedIn, isFalse);
  expect(find.byType(LoginPage), findsOneWidget);
  expect(find.byType(DashboardPage), findsNothing);
  expect(find.byTooltip(StringValue.accountMenu), findsNothing);
  expect(Get.key.currentState?.canPop(), isFalse);
  expect(tester.takeException(), isNull);
}

Future<void> _testCashier(WidgetTester tester) async {
  final adapter = await _openDashboard(
    tester,
    'CASHIER',
    responses: [(500, '{}'), (200, '{"shiftId":1}')],
  );
  expect(find.text(StringValue.dashboardSales), findsNWidgets(2));
  expect(find.text(StringValue.dashboardCatalog), findsNWidgets(2));
  expect(find.text(StringValue.dashboardShifts), findsNWidgets(2));
  expect(find.text(StringValue.dashboardImport), findsNothing);
  expect(find.text(StringValue.dashboardReports), findsNothing);
  expect(find.text(StringValue.dashboardShiftClosed), findsNothing);
  expect(adapter.shiftCalls, 1);

  await tester.tap(
    find.widgetWithText(FilledButton, StringValue.dashboardRetry),
  );
  await tester.pumpAndSettle();
  expect(adapter.shiftCalls, 2);
  expect(find.text(StringValue.dashboardShiftOpen), findsOneWidget);
  await tester.tap(
    find.widgetWithText(FilledButton, StringValue.dashboardResumeSales),
  );
  await tester.pumpAndSettle();
  expect(find.text(StringValue.dashboardUnavailable), findsOneWidget);
  expect(tester.takeException(), isNull);
}

Future<_LoginAdapter> _openDashboard(
  WidgetTester tester,
  String? role, {
  List<(int, String)> responses = const [(200, 'null')],
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(300, 620);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  final auth = _TestAuthService()
    ..saved = LoginResponse(
      accessToken: 'test-access',
      user: User(id: 1, role: role),
    )
    ..isLoggedIn = true;
  Get.put<AuthService>(auth);
  addTearDown(() => Get.reset());
  final dio = BaseApi().dio;
  final original = dio.httpClientAdapter;
  final adapter = _LoginAdapter(shiftResponses: responses);
  dio.httpClientAdapter = adapter;
  addTearDown(() => dio.httpClientAdapter = original);
  await tester.pumpWidget(
    GetMaterialApp(initialRoute: AppPages.dashboard, getPages: AppRoutes.pages),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  return adapter;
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
  expect(
    find.widgetWithText(BaseAppBar, StringValue.loginTitle),
    findsOneWidget,
  );
  expect(find.byTooltip(StringValue.accountMenu), findsNothing);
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
  expect(find.text(StringValue.dashboardImport), findsOneWidget);
  expect(find.text(StringValue.dashboardShiftClosed), findsOneWidget);
  expect(adapter.shiftCalls, 1);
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
  LoginResponse? getToken() => saved;

  @override
  Future<void> saveSession(LoginResponse session) async {
    saved = session;
  }

  @override
  Future<void> clearSession() async {
    saved = null;
    isLoggedIn = false;
  }
}

class _LoginAdapter implements HttpClientAdapter {
  _LoginAdapter({this.shiftResponses = const [(200, 'null')]});

  final List<(int, String)> shiftResponses;
  int calls = 0;
  int shiftCalls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.uri.path == StringValue.apiCurrentShiftPath) {
      expect(options.method, 'GET');
      expect(options.headers['Authorization'], 'Bearer test-access');
      final (code, body) = shiftResponses[shiftCalls++];
      return _jsonResponse(code, body);
    }
    expect(options.uri.path, StringValue.apiLoginPath);
    expect(options.method, 'POST');
    expect(options.headers.containsKey('Authorization'), isFalse);
    expect(options.data, {'username': 'nhanvien', 'password': 'matkhau'});
    calls++;
    return _jsonResponse(
      calls == 1 ? 401 : 200,
      calls == 1 ? '{}' : _sessionJson,
    );
  }

  ResponseBody _jsonResponse(int code, String body) {
    return ResponseBody.fromString(
      body,
      code,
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
  await restored.clearSession();
  expect(restored.getToken(), isNull);
  expect(restored.isLoggedIn, isFalse);
  await Hive.close();
  final afterLogout = await AuthService().init();
  expect(afterLogout.getToken(), isNull);
  expect(afterLogout.isLoggedIn, isFalse);
}

Future<void> _finishTransition(WidgetTester tester) async {
  // The login illustration loops, so only advance the route animation.
  for (var frame = 0; frame < 12; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}
