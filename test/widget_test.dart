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
import 'package:mini_mart_flutter/base/dialog/base_dialog.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/routes/app_routes.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';
import 'package:mini_mart_flutter/core/theme/app_theme.dart';
import 'package:mini_mart_flutter/features/dashboard/view/dashboard.dart';
import 'package:mini_mart_flutter/features/employee_account/view/employee_account_page.dart';
import 'package:mini_mart_flutter/features/login/controller/login_controller.dart';
import 'package:mini_mart_flutter/features/login/model/login_response.dart';
import 'package:mini_mart_flutter/features/login/view/login_page.dart';
import 'package:mini_mart_flutter/features/product/view/inventory_import_page.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_page.dart';
import 'package:mini_mart_flutter/features/splash/controller/splash_controller.dart';
import 'package:mini_mart_flutter/main.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

void main() {
  testWidgets(
    'Cashier can search products but cannot import',
    _testProductReadOnly,
  );
  testWidgets(
    'Manager can remove a barcode and import a batch',
    _testProductManagement,
  );
  testWidgets(
    'Product form preserves input after a duplicate SKU',
    _testCreateProduct,
  );
  testWidgets('Login route, validation and password visibility', _testLogin);
  testWidgets(
    'Base app bar keeps a long title within a narrow layout',
    _testBaseAppBar,
  );
  test('Hive restores the saved login and user', _testSession);
  testWidgets(
    'Expired session on startup requires sign-in',
    _testExpiredStartup,
  );
  testWidgets(
    'Expired session blocks dashboard shortcuts',
    _testExpiredShortcut,
  );
  testWidgets(
    'Expired session blocks protected API calls',
    _testExpiredRequests,
  );
  testWidgets('Expired session blocks protected routes', _testExpiredRoute);
  testWidgets(
    'Concurrent protected 401 responses show one dialog',
    _testUnauthorizedRequests,
  );
  testWidgets('Account menu shows the user and signs out', _testAccountMenu);
  testWidgets('Cashier sees sales and shifts, with no import', _testCashier);
  testWidgets(
    'Admin can validate and create an employee account',
    _testEmployeeAccount,
  );
  testWidgets('Cashier cannot open the employee account route', (tester) async {
    final adapter = await _openDashboard(tester, 'CASHIER');
    Get.toNamed<void>(AppPages.employeeAccount);
    await tester.pumpAndSettle();

    expect(find.byType(EmployeeAccountPage), findsNothing);
    expect(find.byType(DashboardPage), findsOneWidget);
    expect(adapter.employeeRequests, isEmpty);
  });
  testWidgets('Admin cannot open the sales route', (tester) async {
    await _openDashboard(tester, 'ADMIN');
    Get.toNamed<void>(AppPages.sales);
    await tester.pumpAndSettle();
    expect(find.byType(SalesPage), findsNothing);
    expect(find.byType(DashboardPage), findsOneWidget);
  });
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

Future<void> _testProductReadOnly(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'CASHIER');
  await tester.tap(find.text(StringValue.dashboardCatalog).last);
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), 'missing');
  await tester.pumpAndSettle();
  expect(find.text(ProductStrings.noResults), findsOneWidget);
  await tester.enterText(find.byType(TextField), '8931234567890');
  await tester.pumpAndSettle();
  await tester.tap(find.text('Nước suối 500 ml'));
  await tester.pumpAndSettle();
  expect(find.text(ProductStrings.saveDetails), findsNothing);
  expect(find.text(ProductStrings.deactivate), findsNothing);
  Get.toNamed<void>(AppPages.inventoryImport);
  await tester.pumpAndSettle();
  expect(find.byType(InventoryImportPage), findsNothing);
  expect(adapter.productWrites, isEmpty);
}

Future<void> _testProductManagement(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'MANAGER');
  tester.view.physicalSize = const Size(390, 850);
  await tester.pumpAndSettle();
  await tester.tap(find.text(StringValue.dashboardCatalog).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Nước suối 500 ml'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('chai'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(ProductStrings.removeBarcode));
  await tester.tap(find.text(ProductStrings.saveUnit));
  await tester.pumpAndSettle();
  expect(find.textContaining(ProductStrings.noBarcode), findsOneWidget);
  expect(adapter.productWrites.single.data, {'barcode': null});

  Get.until((route) => route.settings.name == AppPages.dashboard);
  await tester.pumpAndSettle();
  await tester.tap(find.text(StringValue.dashboardImport));
  await tester.pumpAndSettle();
  await _submitTestBatch(tester);
  expect(adapter.productWrites.last.data, {
    'productId': 1,
    'batchCode': 'LO-001',
    'qty': 10,
    'importPrice': 8000,
  });
}

Future<void> _submitTestBatch(WidgetTester tester) async {
  await tester.tap(find.text(ProductStrings.chooseProduct));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Nước suối 500 ml · NUOC500').last);
  await tester.pumpAndSettle();
  await tester.enterText(_productInput(ProductStrings.batchCode), ' LO-001 ');
  await tester.enterText(_productInput('Số lượng (chai)'), '10');
  await tester.enterText(_productInput(ProductStrings.importPrice), '8.000');
  await tester.tap(find.text(ProductStrings.confirmImport));
  await tester.pumpAndSettle();
  expect(find.text('${ProductStrings.imported} #5'), findsOneWidget);
}

Future<void> _testCreateProduct(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'ADMIN');
  tester.view.physicalSize = const Size(390, 850);
  await tester.pumpAndSettle();
  await tester.tap(find.text(StringValue.dashboardCatalog).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(ProductStrings.add));
  await tester.pumpAndSettle();
  await tester.enterText(_productInput(ProductStrings.name), 'Trà đào');
  await tester.enterText(_productInput(ProductStrings.sku), 'NUOC500');
  await tester.enterText(_productInput(ProductStrings.baseUnit), 'chai');
  await tester.enterText(_productInput(ProductStrings.unitName), 'chai');
  await tester.enterText(_productInput(ProductStrings.price), '15.000,50');
  await tester.tap(find.text(ProductStrings.save));
  await tester.pumpAndSettle();
  expect(find.text('SKU đã tồn tại'), findsOneWidget);
  expect(find.text('Trà đào'), findsOneWidget);

  await tester.enterText(_productInput(ProductStrings.sku), 'TRA450');
  await tester.tap(find.text(ProductStrings.save));
  await tester.pumpAndSettle();
  expect(find.text('Trà đào'), findsOneWidget);
  expect(adapter.productWrites.last.data, {
    'name': 'Trà đào',
    'sku': 'TRA450',
    'base_unit': 'chai',
    'units': [
      {
        'unit_name': 'chai',
        'conversion_rate': 1,
        'price': 15000.50,
        'barcode': null,
      },
    ],
  });
}

Finder _productInput(String label) => find.descendant(
  of: find.widgetWithText(ProductField, label),
  matching: find.byType(TextFormField),
);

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
  await _prepareSalesStorage(tester);
  final adapter = await _openDashboard(
    tester,
    'CASHIER',
    responses: [(500, '{}'), (200, '{"shiftId":1}'), (200, _openSalesShift)],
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
  expect(find.byType(SalesPage), findsOneWidget);
  expect(find.text('Nước suối 500 ml'), findsOneWidget);
  expect(tester.takeException(), isNull);
}

Future<void> _prepareSalesStorage(WidgetTester tester) async {
  final directory = await tester.runAsync(() async {
    final temp = await Directory.systemTemp.createTemp(
      'mini_mart_dashboard_sales_',
    );
    Hive.init(temp.path);
    await Hive.openBox<String>(StringValue.pendingSalesBox);
    return temp;
  });
  addTearDown(() async {
    await Hive.close();
    await directory?.delete(recursive: true);
  });
}

Future<void> _testEmployeeAccount(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'ADMIN');
  final shortcut = find.text(StringValue.dashboardAccounts);
  await tester.ensureVisible(shortcut);
  await tester.tap(shortcut);
  await tester.pumpAndSettle();
  expect(find.byType(EmployeeAccountPage), findsOneWidget);
  expect(find.text(StringValue.employeeAccountTitle), findsOneWidget);
  final submit = find.widgetWithText(
    FilledButton,
    StringValue.employeeAccountSubmit,
  );
  final fields = find.byType(EditableText);
  await tester.tap(submit);
  await tester.pumpAndSettle();
  expect(find.text(StringValue.loginUsernameRequired), findsOneWidget);
  expect(find.text(StringValue.loginPasswordRequired), findsOneWidget);
  expect(adapter.employeeRequests, isEmpty);

  await tester.enterText(fields.at(1), '  new_staff  ');
  await tester.enterText(fields.last, List.filled(25, 'ệ').join());
  await tester.tap(submit);
  await tester.pumpAndSettle();
  expect(find.text(StringValue.employeePasswordTooLong), findsOneWidget);
  expect(adapter.employeeRequests, isEmpty);

  await tester.enterText(fields.last, ' matkhau ');
  await tester.tap(find.byTooltip(StringValue.loginShowPassword));
  await tester.pumpAndSettle();
  expect(tester.widget<EditableText>(fields.last).obscureText, isFalse);
  await tester.tap(submit);
  await tester.pumpAndSettle();
  expect(find.text(StringValue.employeeUsernameTaken), findsOneWidget);
  expect(adapter.employeeRequests.single, {
    'username': 'new_staff',
    'password': ' matkhau ',
    'role': 'CASHIER',
  });

  await _createManager(tester, adapter, submit);
}

Future<void> _createManager(
  WidgetTester tester,
  _LoginAdapter adapter,
  Finder submit,
) async {
  final fields = find.byType(EditableText);
  await tester.enterText(fields.first, '  Nguyễn Văn An  ');
  await tester.enterText(fields.at(1), 'new_manager');
  final manager = find.text(StringValue.employeeManager);
  await tester.ensureVisible(manager);
  await tester.tap(manager);
  await tester.tap(submit);
  await tester.pumpAndSettle();

  expect(adapter.employeeRequests, hasLength(2));
  expect(adapter.employeeRequests.last, {
    'username': 'new_manager',
    'password': ' matkhau ',
    'fullName': 'Nguyễn Văn An',
    'role': 'MANAGER',
  });
  expect(find.byType(EmployeeAccountPage), findsNothing);
  expect(find.byType(DashboardPage), findsOneWidget);
  expect(find.text(StringValue.employeeAccountSuccess), findsOneWidget);
  expect(Get.find<AuthService>().getToken()?.user?.role, 'ADMIN');
  expect(tester.takeException(), isNull);
}

Future<void> _testExpiredStartup(WidgetTester tester) async {
  final auth = _TestAuthService()
    ..saved = LoginResponse(accessToken: _expiredAccessToken)
    ..isLoggedIn = true;
  _registerAuth(auth);
  expect(auth.isAccessTokenValid(_testAccessToken), isTrue);
  expect(auth.isAccessTokenValid(_expiredAccessToken), isFalse);
  expect(auth.isAccessTokenValid('invalid'), isFalse);
  expect(auth.isAccessTokenValid('eyJhbGciOiJIUzI1NiJ9.e30.test'), isFalse);

  await _finishSplash(tester, leavesSplash: false);
  expect(find.byType(DashboardPage), findsNothing);
  expect(find.byType(BaseDialog), findsOneWidget);
  await _confirmSessionExpiry(tester);
  expect(auth.getToken(), isNull);
}

Future<void> _testExpiredShortcut(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'ADMIN');
  final auth = Get.find<AuthService>() as _TestAuthService;
  auth.saved = LoginResponse(accessToken: _expiredAccessToken);
  final shortcut = find.text(StringValue.dashboardAccounts);
  await tester.ensureVisible(shortcut);
  await tester.tap(shortcut);
  await tester.pumpAndSettle();

  expect(find.byType(EmployeeAccountPage), findsNothing);
  expect(adapter.employeeRequests, isEmpty);
  await _confirmSessionExpiry(tester);
}

Future<void> _testExpiredRequests(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'ADMIN');
  final auth = Get.find<AuthService>() as _TestAuthService;
  auth.saved = LoginResponse(accessToken: _expiredAccessToken);
  await _sendProtectedRequests(tester);
  expect(adapter.shiftCalls, 0);
  await _confirmSessionExpiry(tester);
}

Future<void> _testExpiredRoute(WidgetTester tester) async {
  await _openDashboard(tester, 'ADMIN');
  final auth = Get.find<AuthService>() as _TestAuthService;
  auth.saved = LoginResponse(accessToken: _expiredAccessToken);
  Get.toNamed<void>(AppPages.employeeAccount);
  await tester.pumpAndSettle();

  expect(find.byType(EmployeeAccountPage), findsNothing);
  expect(find.byType(BaseDialog), findsOneWidget);
  await _confirmSessionExpiry(tester);
}

Future<void> _testUnauthorizedRequests(WidgetTester tester) async {
  final adapter = await _openDashboard(
    tester,
    'ADMIN',
    responses: [(401, '{}'), (401, '{}')],
  );
  await _sendProtectedRequests(tester, statusCode: 401);
  expect(adapter.shiftCalls, 2);
  await _confirmSessionExpiry(tester);
}

Future<void> _sendProtectedRequests(
  WidgetTester tester, {
  int? statusCode,
}) async {
  final dio = BaseApi().dio;
  final uri = Uri.parse(
    dio.options.baseUrl,
  ).resolve(StringValue.apiCurrentShiftPath);
  final failure = throwsA(
    isA<DioException>().having(
      (error) => error.response?.statusCode,
      'status',
      statusCode,
    ),
  );
  final requests = [
    expectLater(dio.getUri<Object?>(uri), failure),
    expectLater(dio.getUri<Object?>(uri), failure),
  ];
  await tester.pumpAndSettle();
  await Future.wait(requests);
  if (statusCode == 401) {
    expect(
      Get.find<SessionGuard>().canUseAccessToken(_testAccessToken),
      isFalse,
    );
  }
  await tester.pumpAndSettle();
  expect(find.byType(BaseDialog), findsOneWidget);
  expect(find.text(StringValue.sessionExpiredTitle), findsOneWidget);
}

Future<void> _confirmSessionExpiry(WidgetTester tester) async {
  await tester.tap(find.text(StringValue.sessionSignInAgain));
  await _finishTransition(tester);
  expect(find.byType(LoginPage), findsOneWidget);
  expect(find.byType(DashboardPage), findsNothing);
  expect(find.byType(BaseDialog), findsNothing);
  expect(Get.find<AuthService>().getToken(), isNull);
  expect(Get.key.currentState?.canPop(), isFalse);
}

void _registerAuth(_TestAuthService auth) {
  Get.put<AuthService>(auth);
  Get.put(SessionGuard(auth));
  addTearDown(() => Get.reset());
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
      accessToken: _testAccessToken,
      user: User(id: 1, role: role),
    )
    ..isLoggedIn = true;
  _registerAuth(auth);
  final dio = BaseApi().dio;
  final original = dio.httpClientAdapter;
  final adapter = _LoginAdapter(shiftResponses: responses);
  dio.httpClientAdapter = adapter;
  addTearDown(() => dio.httpClientAdapter = original);
  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.light,
      initialRoute: AppPages.dashboard,
      getPages: AppRoutes.pages,
    ),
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
  _registerAuth(auth);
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

Future<void> _finishSplash(
  WidgetTester tester, {
  bool leavesSplash = true,
}) async {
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
  expect(progress, leavesSplash ? findsNothing : findsOneWidget);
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
  final employeeRequests = <Object?>[];
  final productWrites = <RequestOptions>[];
  int calls = 0;
  int shiftCalls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final productResponse = _productResponse(options);
    if (productResponse != null) return productResponse;
    if (options.uri.path == StringValue.apiCurrentShiftPath) {
      expectSync(options.method, 'GET');
      expectSync(options.headers['Authorization'], 'Bearer $_testAccessToken');
      final (code, body) = shiftResponses[shiftCalls++];
      return _jsonResponse(code, body);
    }
    if (options.uri.path == StringValue.apiCreateUserPath) {
      expect(options.method, 'POST');
      expect(options.headers['Authorization'], 'Bearer $_testAccessToken');
      employeeRequests.add(options.data);
      return employeeRequests.length == 1
          ? _jsonResponse(409, '{}')
          : _jsonResponse(201, '{"id":2}');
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

  ResponseBody? _productResponse(RequestOptions options) {
    final path = options.uri.path;
    if (path == StringValue.apiProductsPath && options.method == 'GET') {
      return _jsonResponse(200, '[$_testProductJson]');
    }
    if (path == StringValue.apiProductsPath && options.method == 'POST') {
      productWrites.add(options);
      if (options.data case {'sku': 'NUOC500'}) {
        return _jsonResponse(409, '{"message":"SKU đã tồn tại"}');
      }
      return _jsonResponse(
        201,
        '{"id":2,"name":"Trà đào","sku":"TRA450","base_unit":"chai","units":[]}',
      );
    }
    if (path == '${StringValue.apiProductsPath}/1/units/3') {
      expect(options.method, 'PATCH');
      productWrites.add(options);
      return _jsonResponse(
        200,
        _testUnitJson.replaceFirst('"8931234567890"', 'null'),
      );
    }
    if (path == StringValue.apiInventoryImportPath) {
      expect(options.method, 'POST');
      productWrites.add(options);
      return _jsonResponse(201, '{"batchId":5}');
    }
    return null;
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

const _testAccessToken = 'eyJhbGciOiJIUzI1NiJ9.eyJleHAiOjQxMDI0NDQ4MDB9.test';
const _expiredAccessToken = 'eyJhbGciOiJIUzI1NiJ9.eyJleHAiOjk0NjY4NDgwMH0.test';
const _sessionJson =
    '{"accessToken":"$_testAccessToken","refreshToken":"test-refresh",'
    '"user":{"id":1,"role":"MANAGER"}}';
const _testUnitJson =
    '{"id":3,"unit_name":"chai","conversion_rate":1,'
    '"barcode":"8931234567890","price":"10000.00"}';
const _testProductJson =
    '{"id":1,"name":"Nước suối 500 ml","sku":"NUOC500",'
    '"base_unit":"chai","units":[$_testUnitJson]}';
const _openSalesShift =
    '{"shiftId":1,"openingCash":100000,"openedAt":"2026-12-08T02:00:00.000Z"}';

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
