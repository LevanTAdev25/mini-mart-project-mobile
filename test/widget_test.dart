import 'package:mini_mart_flutter/const/manager_shift_strings.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_hub_view.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/inventory/view/manager_inventory_view.dart';
import 'package:mini_mart_flutter/features/inventory/view/manager_batch_pages.dart';
import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:mini_mart_flutter/base/widget/base_network_banner.dart';
import 'package:mini_mart_flutter/base/widget/base_network_refresh.dart';
import 'package:mini_mart_flutter/core/service/network_status_service.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'dart:io';
import 'dart:ui' as ui show ImageByteFormat;

import 'package:flutter/foundation.dart' show listEquals;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/widget/base_hero_page.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/dialog/base_dialog.dart';
import 'package:mini_mart_flutter/base/appbar/base_account_menu.dart';
import 'package:mini_mart_flutter/base/navigation/base_bottom_navigation.dart';
import 'package:mini_mart_flutter/base/responsive/base_adaptive_grid.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/base/responsive/base_responsive.dart';
import 'package:mini_mart_flutter/base/widget/base_liquid_fill.dart';
import 'package:mini_mart_flutter/base/widget/base_date_section.dart';
import 'package:mini_mart_flutter/base/widget/base_liquid_glass.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/base_font.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/product/view/manager_catalog_view.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/const/role_strings.dart';
import 'package:mini_mart_flutter/const/manager_home_strings.dart';
import 'package:mini_mart_flutter/const/manager_invoice_strings.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/sales_report_strings.dart';
import 'package:mini_mart_flutter/features/sales_report/model/report_period.dart';
import 'package:mini_mart_flutter/features/sales_report/model/sales_report.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/routes/app_routes.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';
import 'package:mini_mart_flutter/core/theme/app_theme.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/dashboard/view/dashboard.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_view.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_widgets.dart';
import 'package:mini_mart_flutter/features/employee_account/view/employee_account_page.dart';
import 'package:mini_mart_flutter/features/product/view/catalog_page.dart';
import 'package:mini_mart_flutter/features/login/controller/login_controller.dart';
import 'package:mini_mart_flutter/features/login/model/login_response.dart';
import 'package:mini_mart_flutter/features/login/view/login_page.dart';
import 'package:mini_mart_flutter/features/product/view/inventory_import_page.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_page.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/features/splash/controller/splash_controller.dart';
import 'package:mini_mart_flutter/main.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

part 'responsive_cases.dart';
part 'network_cases.dart';

void main() {
  _networkCases();
  for (final size in _screenSizes) {
    for (final scale in _textScales) {
      for (final (label, status) in [
        (ManagerShiftStrings.pending, null),
        (ManagerShiftStrings.open, 'OPEN'),
        (ManagerShiftStrings.closed, 'CLOSED'),
      ]) {
        testWidgets('Shift refresh $status at $size x$scale', (tester) async {
          final api = await _openDashboard(tester, 'MANAGER');
          tester.view.physicalSize = size;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpAndSettle();
          await _tapManagerTab(tester, ManagerHomeStrings.navShiftsAndOrders);
          await tester.pumpAndSettle();
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          await _testShiftRefresh(tester, api, status);
        });
      }
    }
  }
  for (final size in _screenSizes) {
    for (final scale in _textScales) {
      testWidgets('Manager invoice tab keeps navigation at $size x$scale', (
        tester,
      ) async {
        await _openDashboard(tester, 'MANAGER');
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        await _testManagerInvoiceTab(tester);
      });
    }
  }
  testWidgets(
    'Manager home invoices return to home without bottom navigation',
    (tester) async {
      await _openDashboard(tester, 'MANAGER');
      final link = find.text(InvoiceStrings.title);
      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.byType(ManagerBottomNav).hitTestable(), findsNothing);
      expect(find.text('ORD42'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ManagerBottomNav).hitTestable(), findsOneWidget);
      expect(find.byType(ManagerHomeView), findsOneWidget);
    },
  );
  testWidgets(
    'Duplicate barcode offers restore without overwriting saved fields',
    _testDuplicateRestore,
  );
  testWidgets('Restore requires confirmation and allows retry', _testRestore);
  testWidgets(
    'Manager can filter inactive products and return to sales',
    _testInactive,
  );
  testWidgets(
    'Manager catalog opens the selected inventory tab on a narrow screen',
    _testManagerCatalogInventory,
  );
  testWidgets(
    'Warehouse headers align when switching between tabs',
    _testWarehouseHeaders,
  );
  testWidgets(
    'Compact product tabs react across the full touch target',
    _testCompactButtonTarget,
  );
  testWidgets(
    'BaseButton accepts a size and uses the same Material color',
    _testBaseButtonSize,
  );
  testWidgets(
    'Cashier actions stay centered and flat across screen sizes',
    _cashierButtons,
  );
  testWidgets(
    'Decorated buttons support mouse and keyboard without press overlays',
    _testButtonFeedback,
  );
  testWidgets(
    'Holding Material controls leaves their painted pixels unchanged',
    _testMaterialPressPixels,
  );
  testWidgets(
    'Local foreground colors do not add ink when holding back or segment buttons',
    _testLocalButtonColors,
  );
  testWidgets(
    'Warehouse filters and manager navigation have no pointer feedback',
    _testFlatWarehouseControls,
  );
  testWidgets(
    'Home section titles match and Scan has its gold rim',
    _testHomeStyles,
  );
  testWidgets(
    'Manager catalog remains usable with large text on a narrow screen',
    _testManagerCatalogLargeText,
  );
  testWidgets(
    'Manager keeps one bottom bar and the product controller across repeated visits',
    _testManagerCatalogTabLifecycle,
  );
  testWidgets(
    'Manager switches all tabs without remounting the bottom bar or report',
    _testManagerTabs,
  );
  testWidgets('Admin compares days and switches to shifts', _testReport);
  testWidgets(
    'Admin returns to the same catalog after dismissing the shift sheet',
    _testCatalogShift,
  );
  testWidgets(
    'Manager home stops at the bottom and refreshes from the top',
    _testManagerHomeScroll,
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );
  testWidgets(
    'Manager background reaches the bottom inset and navigation stays tappable',
    _testManagerBottomInset,
  );
  testWidgets(
    'Manager refresh animates skeletons until updated data arrives',
    (tester) => _testManagerHomeSkeleton(tester, statusCode: 200),
  );
  testWidgets(
    'Manager refresh stays visible for 1.2 seconds with an immediate response',
    _testFastManagerRefresh,
  );
  testWidgets(
    'Manager refresh uses static skeletons with reduced motion and clears on error',
    (tester) => _testManagerHomeSkeleton(tester, statusCode: 500),
  );
  testWidgets('Admin retries report and keeps the chosen group', _retryReport);
  testWidgets('Cashier cannot request sales reports', (tester) async {
    final adapter = await _openDashboard(tester, 'CASHIER');
    Get.toNamed<void>(AppPages.salesReport);
    await tester.pumpAndSettle();
    expect(find.byType(DashboardPage), findsOneWidget);
    expect(adapter.reports, isEmpty);
  });
  testWidgets(
    'Cashier can search products but cannot import',
    _testProductReadOnly,
  );
  testWidgets(
    'Manager can remove a barcode and import a batch',
    _testProductManagement,
  );
  testWidgets(
    'Import shows red required errors and clears only the field tapped',
    _testImportRequiredErrors,
  );
  testWidgets(
    'Manager product form clears field error on tap without losing text',
    _testManagerFieldErrorReset,
  );
  testWidgets(
    'Product form preserves input after a duplicate SKU',
    _testCreateProduct,
  );
  testWidgets('Liquid fill adapts to phone sizes', _testLiquidFill);
  testWidgets('Login route, validation and password visibility', _testLogin);
  testWidgets(
    'Base app bar keeps a long title within a narrow layout',
    _testBaseAppBar,
  );
  test('Hive restores the saved login and user', _testSession);
  testWidgets('Rejected refresh blocks startup', _testRefreshStartup);
  testWidgets(
    'Startup rotates before dashboard, resume rejects revoked session',
    _testRotationLifecycle,
  );
  testWidgets(
    'Concurrent refresh rejection prompts once',
    _testRejectedRotation,
  );
  testWidgets('Resume retries transient refresh errors', _testRefreshResume);
  testWidgets(
    'Splash water drains only after home data',
    _testWaterWaitsForData,
  );
  testWidgets('Splash water stops waiting after 3s', _testWaterStopsWaiting);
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
  testWidgets('Cashier account info uses the shared dialog', (tester) async {
    await _openDashboard(tester, 'CASHIER');
    Get.to<void>(() => const Scaffold(body: Center(child: BaseAccountMenu())));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(StringValue.accountMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringValue.accountInfo));
    await tester.pumpAndSettle();
    _expectCashierDialog(tester, StringValue.accountInfo);
    expect(find.text('${StringValue.accountRole}: CASHIER'), findsOneWidget);
    await tester.tap(find.text(StringValue.accountClose));
    await tester.pumpAndSettle();
    expect(find.byType(BaseDialog), findsNothing);
  });
  testWidgets(
    'Cashier session expiry uses the flat dialog and cannot be dismissed',
    (tester) async {
      await _openDashboard(tester, 'CASHIER');
      final auth = Get.find<AuthService>();
      Get.find<SessionGuard>().requestSignIn(auth.accessToken!);
      await tester.pumpAndSettle();
      _expectCashierDialog(tester, StringValue.sessionExpiredTitle);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(BaseDialog), findsOneWidget);
      await _confirmSessionExpiry(tester);
    },
  );
  testWidgets('Cashier password dialog fits different screens and text sizes', (
    tester,
  ) async {
    await _openPasswordDialog(tester);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in _screenSizes) {
      for (final scale in _textScales) {
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpAndSettle();
        final cancel = find.text(InvoiceStrings.cancel);
        await tester.ensureVisible(cancel);
        await tester.pumpAndSettle();
        expect(cancel.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
  });
  testWidgets(
    'Concurrent protected 401 responses show one dialog',
    _testUnauthorizedRequests,
  );
  testWidgets('Cashier password dialog validates, toggles and cancels', (
    tester,
  ) async {
    await _openPasswordDialog(tester);
    expect(find.text(CashierStrings.passwordWarning), findsOneWidget);
    final fields = find.byType(TextField);
    bool hidden(int index) =>
        tester.widget<TextField>(fields.at(index)).obscureText;
    expect(hidden(0), isTrue);
    expect(hidden(1), isTrue);
    await tester.tap(find.byTooltip(StringValue.loginShowPassword).first);
    await tester.pumpAndSettle();
    expect(hidden(0), isFalse);
    expect(hidden(1), isTrue);
    await tester.tap(find.byTooltip(StringValue.loginShowPassword));
    await tester.pumpAndSettle();
    expect(hidden(1), isFalse);
    await tester.enterText(fields.last, 'x');
    await _tapPasswordAction(tester, CashierStrings.updatePassword);
    expect(find.text(StringValue.loginPasswordRequired), findsOneWidget);
    expect(find.text(StringValue.employeePasswordTooShort), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await _tapPasswordAction(tester, InvoiceStrings.cancel);
    expect(find.text(CashierStrings.passwordTitle), findsNothing);
    expect(find.text(CashierStrings.profile), findsOneWidget);
  });
  testWidgets('Cashier password update clears session and opens login', (
    tester,
  ) async {
    await _submitPasswordChange(tester);
    expect(Get.find<AuthService>().isLoggedIn, isFalse);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text(CashierStrings.passwordChanged), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text(CashierStrings.passwordChanged), findsNothing);
  });
  testWidgets(
    'Failed password change keeps the dialog without success notice',
    (tester) async {
      await _submitPasswordChange(tester, fail: true);
      expect(Get.find<AuthService>().isLoggedIn, isTrue);
      expect(find.text(CashierStrings.passwordTitle), findsOneWidget);
      expect(find.text(CashierStrings.passwordChanged), findsNothing);
    },
  );
  testWidgets(
    'Admin personal password change shows the shared success notice',
    (tester) async {
      await _openDashboard(tester, 'ADMIN');
      await tester.tap(find.byTooltip(StringValue.accountMenu));
      await tester.pumpAndSettle();
      await _tapPasswordAction(tester, StringValue.changePassword);
      expect(find.text(CashierStrings.passwordWarning), findsOneWidget);
      final fields = find.byType(TextField);
      await tester.enterText(fields.first, 'a' * 8);
      await tester.enterText(fields.last, 'b' * 8);
      await _tapPasswordAction(tester, CashierStrings.updatePassword);
      await _agree(tester);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text(CashierStrings.passwordChanged), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text(CashierStrings.passwordChanged), findsNothing);
    },
  );
  testWidgets('Cashier logout does not show a password change notice', (
    tester,
  ) async {
    await _openDashboard(tester, 'CASHIER');
    await tester.tap(find.text(SalesStrings.profile));
    await tester.pumpAndSettle();
    final logout = find.text(CashierStrings.logout);
    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(logout);
    await _agree(tester);
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text(CashierStrings.passwordChanged), findsNothing);
  });
  for (final (scenario, status, body, name, initials) in [
    (
      'full name',
      200,
      '{"fullName":"  Nguyễn Thị Ánh  ","username":"anh01"}',
      'Nguyễn Thị Ánh',
      'NÁ',
    ),
    ('username', 200, '{"fullName":"  ","username":"  anh01 "}', 'anh01', 'AN'),
    ('empty profile', 200, '{}', StringValue.employeeCashier, 'TN'),
    ('profile error', 500, '{}', StringValue.employeeCashier, 'TN'),
  ]) {
    testWidgets('Cashier greeting uses $scenario', (tester) async {
      final api = await _openDashboard(
        tester,
        'CASHIER',
        profileResponse: (status, body),
      );
      final home = find.byType(CashierHomeView);
      expect(
        find.descendant(of: home, matching: find.text(name)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(CircleAvatar),
          matching: find.text(initials),
        ),
        findsOneWidget,
      );
      expect(api.shiftCalls, 1);
      expect(api.profileCalls, 1);
    });
  }
  testWidgets('Cashier opens personal account and returns home', (
    tester,
  ) async {
    await _openDashboard(tester, 'CASHIER');
    await tester.tap(find.text(SalesStrings.profile));
    await tester.pumpAndSettle();
    expect(find.text(CashierStrings.profile), findsOneWidget);
    expect(find.text(StringValue.changePassword), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text(CashierStrings.logoutAll), findsOneWidget);
    await tester.tap(find.text(SalesStrings.home));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardPage), findsOneWidget);
  });
  testWidgets(
    'Cashier switches between profile and sales without duplicating POS',
    (tester) async {
      await _prepareSalesStorage(tester);
      final api = await _openDashboard(
        tester,
        'CASHIER',
        responses: [
          (200, _openSalesShift),
          (200, _openSalesShift),
          (200, 'null'),
        ],
      );
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text(SalesStrings.profile));
        await tester.pumpAndSettle();
        expect(find.text(CashierStrings.profile), findsOneWidget);
        await tester.tap(find.text(SalesStrings.title));
        await tester.pumpAndSettle();
        expect(find.byType(SalesPage), findsOneWidget);
        expect(api.shiftCalls, 2);
      }
      await tester.tap(find.text(SalesStrings.home));
      await tester.pumpAndSettle();
      expect(find.text(StringValue.dashboardShiftClosed), findsOneWidget);
      expect(api.shiftCalls, 3);
    },
  );
  testWidgets('Account menu shows the user and signs out', _testAccountMenu);
  testWidgets('Cashier sees sales and shifts, with no import', _testCashier);
  testWidgets('Home hero scrolls with its first card', _heroScrollsWithCard);
  testWidgets('Status icons follow the content', _statusIconsFollowContent);
  testWidgets(
    'Cashier refresh needs a deliberate pull and stays visible',
    _shortPull,
  );
  testWidgets(
    'Cashier refresh recovers after connection loss',
    _cashierRecovery,
  );
  testWidgets(
    'Cashier refresh works at all screen sizes',
    _cashierRefreshSizes,
  );
  testWidgets(
    'Orders scan goes through POS with an active shift',
    (tester) async {
      await _prepareSalesStorage(tester);
      await _openDashboard(
        tester,
        'CASHIER',
        responses: List.filled(3, (200, _openSalesShift)),
      );
      await tester.tap(find.text(SalesStrings.orders));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(SalesStrings.scan));
      await tester.pumpAndSettle();
      expect(find.text(SalesStrings.scanTitle), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SalesPage), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets('Cashier order tabs reuse POS and return to home', (
    tester,
  ) async {
    await _prepareSalesStorage(tester);
    final api = await _openDashboard(
      tester,
      'CASHIER',
      responses: List.filled(4, (200, _openSalesShift)),
    );
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    final bar = find.byType(BaseBottomNavigation, skipOffstage: false);
    final original = tester.element(bar);
    Future<void> selectTab(String label) async {
      await tester.tap(find.descendant(of: bar, matching: find.text(label)));
      await tester.pumpAndSettle();
      expect(bar, findsOneWidget);
      expect(tester.element(bar), same(original));
      expect(Get.currentRoute, AppPages.dashboard);
    }

    api.availableStock = 10;
    await selectTab(SalesStrings.orders);
    expect(find.byTooltip(SalesStrings.scan), findsOneWidget);
    final code = tester.getCenter(find.text('ORD42'));
    final amount = tester.getCenter(find.text('20.000 ₫'));
    expect(amount.dx, greaterThan(code.dx));
    expect(amount.dy, closeTo(code.dy, 8));
    await selectTab(SalesStrings.profile);
    expect(find.text(CashierStrings.profile), findsOneWidget);
    await selectTab(SalesStrings.orders);
    await selectTab(SalesStrings.title);
    expect(find.byType(SalesPage), findsOneWidget);
    await tester.tap(find.byTooltip(SalesStrings.plus).first);
    await tester.pumpAndSettle();
    expect(find.text(SalesStrings.checkout), findsOneWidget);
    await selectTab(SalesStrings.orders);
    await selectTab(SalesStrings.title);
    expect(find.text(SalesStrings.checkout), findsOneWidget);
    expect(find.byType(SalesPage, skipOffstage: false), findsOneWidget);
    expect(api.shiftCalls, 3);
    await selectTab(SalesStrings.orders);
    await selectTab(SalesStrings.home);
    expect(find.byType(DashboardPage), findsOneWidget);
    expect(api.shiftCalls, 4);
    await selectTab(SalesStrings.title);
    expect(find.text(SalesStrings.checkout), findsOneWidget);
    expect(api.orderQueries, hasLength(3));
    expect(api.orderQueries.every((query) => query['shiftId'] == '1'), isTrue);
  });
  testWidgets('View all opens current shift even after switching filters', (
    tester,
  ) async {
    final api = await _openDashboard(
      tester,
      'CASHIER',
      responses: List.filled(3, (200, _openSalesShift)),
    );
    for (var visit = 0; visit < 2; visit++) {
      final button = find.text(CashierStrings.viewAll);
      await tester.ensureVisible(button);
      await tester.pump();
      expect(button.hitTestable(), findsOneWidget);
      expect(
        DefaultTextStyle.of(tester.element(button)).style.color,
        BaseColor.tetBurgundy,
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      _expectSelectedChip('${CashierStrings.currentShift} (#1)');
      expect(api.orderQueries.last['shiftId'], '1');
      if (visit == 1) {
        Get.find<InvoiceController>().rows.clear();
        await tester.pumpAndSettle();
        expect(find.text(CashierStrings.noMatchingOrders), findsOneWidget);
        expect(find.text(CashierStrings.noMatchingOrdersHint), findsOneWidget);
        expect(
          tester.widget<Icon>(find.byIcon(Icons.receipt_long_outlined)).color,
          BaseColor.tetBurgundy,
        );
        break;
      }
      await _tapInvoiceChip(tester, InvoiceStrings.done);
      await tester.tap(find.text(SalesStrings.home));
      await tester.pumpAndSettle();
    }
  });
  testWidgets('Cashier can leave POS without opening a shift', (tester) async {
    await _prepareSalesStorage(tester);
    await _openDashboard(
      tester,
      'CASHIER',
      responses: List.filled(3, (200, 'null')),
    );
    await tester.tap(find.text(SalesStrings.title).last);
    await tester.pumpAndSettle();
    expect(find.text(SalesStrings.shiftRequired), findsOneWidget);
    await tester.tap(find.text(SalesStrings.profile));
    await tester.pumpAndSettle();
    expect(find.text(CashierStrings.profile), findsOneWidget);
    await tester.tap(find.text(SalesStrings.home));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardPage), findsOneWidget);
    expect(find.byType(SalesPage), findsNothing);
    expect(find.byType(CashierHomeView), findsOneWidget);
  });
  test('Cashier history merges pages by Vietnam day across midnight', () {
    final times = [
      DateTime.utc(2026, 12, 18, 17),
      DateTime.utc(2026, 12, 18, 16, 59),
      DateTime.utc(2026, 12, 19, 3),
    ];
    final rows = groupByVietnamDay(times, (time) => time);
    expect(rows.map((row) => row.count), [2, null, 1]);
    expect(
      InvoiceStrings.dayLabel(rows.first.day, times.last),
      InvoiceStrings.today,
    );
    expect(
      InvoiceStrings.dayLabel(rows.last.day, times.last),
      InvoiceStrings.yesterday,
    );
  });
  testWidgets('Cashier chips select exactly one order filter', (tester) async {
    final api = await _openDashboard(
      tester,
      'CASHIER',
      responses: List.filled(3, (200, _openSalesShift)),
    );
    await tester.tap(find.text(SalesStrings.orders));
    await tester.pumpAndSettle();
    const shift = '${CashierStrings.currentShift} (#1)';
    void check(String label, String? status) {
      _expectSelectedChip(label);
      expect(find.text(CashierStrings.ordersCount(1)), findsOneWidget);
      final query = api.orderQueries.last;
      expect(query['shiftId'], label == shift ? '1' : null);
      expect(query['status'], status);
      if (status == 'CANCELLED') {
        expect(find.text(InvoiceStrings.cancelled), findsOneWidget);
      }
    }

    expect(find.byIcon(Icons.date_range_outlined), findsNothing);
    check(shift, null);
    for (final (label, status) in [
      (StringValue.all, null),
      (InvoiceStrings.done, 'COMPLETED'),
      (InvoiceStrings.returns, 'REFUNDED'),
      (InvoiceStrings.cancelledOrders, 'CANCELLED'),
      (StringValue.all, null),
      (shift, null),
    ]) {
      await _tapInvoiceChip(tester, label);
      check(label, status);
    }
  });
  testWidgets(
    'Invoice sheet keeps history controller after repeated dismissals',
    (tester) async {
      final api = await _openDashboard(
        tester,
        'CASHIER',
        responses: List.filled(2, (200, 'null')),
      );
      await tester.tap(find.text(SalesStrings.orders));
      await tester.pumpAndSettle();
      final history = Get.find<InvoiceController>();
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('ORD42'));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(Get.find<InvoiceController>(), same(history));
        expect(history.isClosed, isFalse);
        await _tapInvoiceChip(
          tester,
          i == 0 ? InvoiceStrings.done : InvoiceStrings.returns,
        );
        expect(
          api.orderQueries.last['status'],
          i == 0 ? 'COMPLETED' : 'REFUNDED',
        );
        final reload = history.reload();
        await tester.pumpAndSettle();
        await reload;
        expect(find.text('ORD42'), findsOneWidget);
      }
      expect(api.orderQueries, hasLength(5));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(CashierHomeView), findsOneWidget);
      await tester.tap(find.text(SalesStrings.orders));
      await tester.pumpAndSettle();
      expect(Get.find<InvoiceController>(), same(history));
      expect(api.orderQueries, hasLength(5));
      await tester.tap(find.text(SalesStrings.profile));
      await tester.pumpAndSettle();
      final logout = find.text(CashierStrings.logout);
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(logout);
      await _agree(tester);
      await tester.pumpAndSettle();
      expect(history.isClosed, isTrue);
      expect(Get.isRegistered<InvoiceController>(), isFalse);
    },
  );
  testWidgets('Current shift filter never falls back to all cashier orders', (
    tester,
  ) async {
    final api = await _openDashboard(
      tester,
      'CASHIER',
      responses: [...List.filled(3, (200, 'null')), (200, _openSalesShift)],
    );
    await tester.tap(find.text(SalesStrings.orders));
    await tester.pumpAndSettle();
    expect(api.orderQueries, hasLength(1));
    _expectSelectedChip(StringValue.all);
    await tester.tap(find.text(CashierStrings.currentShift));
    await tester.pumpAndSettle();
    expect(find.text(StringValue.dashboardShiftClosed), findsOneWidget);
    expect(find.text('ORD42'), findsNothing);
    expect(api.orderQueries, hasLength(1));
    await tester.tap(find.text(StringValue.dashboardRetry));
    await tester.pumpAndSettle();
    expect(api.orderQueries.last['shiftId'], '1');
    expect(find.text('ORD42'), findsOneWidget);
    await tester.tap(find.text('ORD42'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 12));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('${CashierStrings.currentShift} (#1)'), findsOneWidget);
    expect(api.orderQueries, hasLength(2));
  });
  for (final role in ['ADMIN', 'CASHIER', 'MANAGER']) {
    testWidgets('$role can open invoices without an active shift', (
      tester,
    ) async {
      await _openDashboard(
        tester,
        role,
        responses: List.filled(2, (200, 'null')),
      );
      final link = find.text(InvoiceStrings.title);
      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(
        find.text(switch (role) {
          'CASHIER' => InvoiceStrings.orders,
          'MANAGER' => ManagerShiftStrings.hubTitle,
          _ => InvoiceStrings.history,
        }),
        findsOneWidget,
      );
      await tester.tap(find.text('ORD42'));
      await tester.pumpAndSettle();
      expect(find.text(InvoiceStrings.detail), findsOneWidget);
      expect(find.text('Nước suối'), findsOneWidget);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(
        find.text(InvoiceStrings.refund),
        role == 'CASHIER' ? findsNothing : findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('ORD42'), findsOneWidget);
    });
  }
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
  testWidgets(
    'Admin warehouse shares batch cards and keeps signed adjustments',
    (tester) async {
      await _openDashboard(tester, 'ADMIN');
      Get.toNamed<void>(AppPages.inventory);
      await tester.pumpAndSettle();
      expect(find.byType(SharedInventoryView), findsOneWidget);
      expect(find.text('LO-001'), findsOneWidget);
      final adjust = find.text(StockStrings.adjust);
      await tester.ensureVisible(adjust);
      await tester.tap(adjust);
      await tester.pumpAndSettle();
      expect(find.text(StockStrings.delta), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    },
  );
  testWidgets('Manager can adjust a batch and reload its quantity', (
    tester,
  ) async {
    final adapter = await _openDashboard(tester, 'MANAGER');
    Get.toNamed<void>(AppPages.inventory);
    await tester.pumpAndSettle();
    expect(find.text('LO-001'), findsOneWidget);
    expect(find.text('5 chai'), findsOneWidget);
    await tester.tap(find.text('LO-001'));
    await tester.pumpAndSettle();
    final action = find.text(StockStrings.stocktakeAction);
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '3');
    await tester.enterText(find.byType(TextFormField).last, 'Kiểm kê kho');
    await tester.pump();
    final confirm = find.text(StockStrings.confirmStocktake);
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    await tester.tap(find.text(ConfirmStrings.cancel));
    await tester.pumpAndSettle();
    expect(adapter.stock, 5);
    await tester.tap(confirm);
    await _agree(tester);
    expect(adapter.stock, 3);
    expect(find.text(StockStrings.stocktakeRecorded), findsOneWidget);
    expect(find.text('3 chai'), findsOneWidget);
    await tester.tap(find.text(StockStrings.warehouseAction));
    await tester.pumpAndSettle();
    expect(find.text('3 chai'), findsOneWidget);
  });
  testWidgets(
    'Manager can switch batches before entering the stocktake count',
    (tester) async {
      await _openDashboard(tester, 'MANAGER');
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      await tester.tap(find.text(ManagerHomeStrings.opStocktake));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nước suối 500 ml'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('LO-001'), findsNothing);
      expect(find.byType(ManagerBatchPickerPage), findsOneWidget);
      await tester.tap(find.text('Nước suối 500 ml'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('LO-001'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '4');
      await tester.tap(find.text(StockStrings.changeBatch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('LO-002'));
      await tester.pumpAndSettle();
      expect(find.text('LO-002'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller!
            .text,
        isEmpty,
      );
      await tester.enterText(find.byType(TextFormField).first, '10');
      await tester.pumpAndSettle();
      expect(find.text('-2 chai'), findsOneWidget);
    },
  );
  testWidgets(
    'Stock cards label thresholds and long movement details on narrow screens',
    (tester) async {
      await _openDashboard(tester, 'MANAGER');
      Get.toNamed<void>(AppPages.inventory);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(StockStrings.viewLowStockButton));
      await tester.tap(find.text(StockStrings.viewLowStockButton));
      await tester.pumpAndSettle();
      expect(find.text(StockStrings.lowStockTitle), findsOneWidget);
      expect(find.text(StockStrings.limit), findsOneWidget);
      expect(find.text('10 chai'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      Get.toNamed<void>(AppPages.inventory, arguments: StockTab.movements);
      await tester.pumpAndSettle();
      expect(find.text(StockStrings.movementsTitle), findsOneWidget);
      expect(find.text('-2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Refund dialog shows the amount and can be cancelled on a narrow screen',
    (tester) async {
      await _openDashboard(tester, 'MANAGER');
      Get.toNamed<void>(AppPages.invoiceDetail, arguments: '42');
      await tester.pumpAndSettle();
      final refund = find.text(InvoiceStrings.refund);
      await tester.ensureVisible(refund);
      await tester.pumpAndSettle();
      expect(refund.hitTestable(), findsOneWidget);
      await tester.tap(refund);
      await tester.pumpAndSettle();
      expect(find.text(InvoiceStrings.refundTotal), findsOneWidget);
      expect(find.text(InvoiceStrings.refundWarning), findsOneWidget);
      await tester.ensureVisible(find.text(InvoiceStrings.cancel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(InvoiceStrings.cancel));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(InvoiceStrings.completed), findsOneWidget);
    },
  );
  testWidgets('Manager reads staff and roles with no mutation controls', (
    tester,
  ) async {
    await _openDashboard(tester, 'MANAGER');
    final staff = find.text(ManagerHomeStrings.opStaff);
    await tester.ensureVisible(staff);
    await tester.tap(staff);
    await tester.pumpAndSettle();
    expect(find.textContaining('staff01'), findsOneWidget);
    expect(find.text(StringValue.employeeAccountTitle), findsNothing);
    await tester.tap(find.text(RoleStrings.title).last);
    await tester.pumpAndSettle();
    expect(find.text('STOCK'), findsOneWidget);
    expect(find.text(RoleStrings.create), findsNothing);
    await tester.tap(find.text('STOCK'));
    await tester.pumpAndSettle();
    expect(find.text('Kho'), findsOneWidget);
    expect(find.text(RoleStrings.edit), findsNothing);
  });
  testWidgets('Admin opens the employee directory and edit dialog', (
    tester,
  ) async {
    await _openDashboard(tester, 'ADMIN');
    Get.toNamed<void>(AppPages.employeeAccount);
    await tester.pumpAndSettle();
    expect(find.text(StringValue.employees), findsOneWidget);
    expect(find.textContaining('staff01'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<bool>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringValue.editStaff));
    await tester.pumpAndSettle();
    expect(find.byType(SwitchListTile), findsOneWidget);
  });
  testWidgets('Manager opens inventory valuation and top products', (
    tester,
  ) async {
    await _openDashboard(tester, 'MANAGER');
    Get.toNamed<void>(AppPages.salesReport);
    await tester.pumpAndSettle();
    await tester.tap(find.text(ReportStrings.inventoryTab));
    await tester.pumpAndSettle();
    expect(find.text(ReportStrings.stockValue), findsOneWidget);
    await tester.tap(find.text(ReportStrings.productTab));
    await tester.pumpAndSettle();
    expect(find.text('Milk'), findsOneWidget);
  });
  testWidgets('Manager can open reports', (tester) async {
    final adapter = await _openDashboard(tester, 'MANAGER');
    Get.toNamed<void>(AppPages.salesReport);
    await tester.pumpAndSettle();
    expect(adapter.reports, hasLength(2));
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
    expect(find.text(StringValue.dashboardShifts), findsNWidgets(2));
    expect(find.text(StringValue.shiftPendingTitle), findsOneWidget);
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
  _responsiveTests();
}

Future<void> _testCatalogShift(WidgetTester tester) async {
  final api = await _openDashboard(tester, 'ADMIN');
  await tester.tap(find.text(StringValue.dashboardCatalog).last);
  await tester.pumpAndSettle();
  final catalog = find.byType(SharedCatalogView);
  final original = tester.element(catalog);
  await tester.tap(find.text(StringValue.dashboardShifts));
  await tester.pumpAndSettle();
  expect(find.byType(BottomSheet), findsOneWidget);
  expect(find.text(CashierStrings.open), findsOneWidget);
  expect(find.text(StringValue.shiftHistoryTitle), findsOneWidget);
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  expect(find.byType(BottomSheet), findsNothing);
  expect(tester.element(catalog), same(original));
  expect(api.shiftCalls, 1);
}

Future<void> _testDuplicateRestore(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'ADMIN');
  tester.view.physicalSize = const Size(390, 850);
  await tester.pumpAndSettle();
  await tester.tap(find.text(StringValue.dashboardCatalog).last);
  await tester.pumpAndSettle();
  expect(find.byType(SharedCatalogView), findsOneWidget);
  await tester.tap(find.text(ProductStrings.createNew));
  await tester.pumpAndSettle();
  await tester.enterText(_productInput(ProductStrings.name), 'Cam mới');
  await tester.enterText(_productInput(ProductStrings.skuLabel), 'NEW');
  await tester.enterText(_productInput(ProductStrings.baseUnit), 'chai');
  await tester.enterText(_productInput(ProductStrings.unitName), 'chai');
  await tester.enterText(_productInput(ProductStrings.price), '10000');
  await tester.enterText(_productInput(ProductStrings.barcodeLabel), '0123456');
  await _submitProduct(tester);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  expect(find.text(ProductStrings.duplicate), findsOneWidget);
  expect(find.textContaining('CAM01'), findsOneWidget);
  await tester.tap(find.text(ProductStrings.cancel));
  await tester.pumpAndSettle();
  expect(find.text('Cam mới'), findsOneWidget);
  expect(adapter.productWrites, hasLength(1));
  await _submitProduct(tester);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.tap(find.text(ProductStrings.restore));
  await tester.pumpAndSettle();
  expect(adapter.productWrites.last.data, {'is_active': true});
  expect(find.text('Nước cam'), findsOneWidget);
  expect(find.text(ProductStrings.restored), findsOneWidget);
}

Future<void> _testRestore(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'ADMIN');
  tester.view.physicalSize = const Size(390, 850);
  await tester.pumpAndSettle();
  await tester.tap(find.text(StringValue.dashboardCatalog).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(ProductStrings.catalogInactive));
  await tester.pumpAndSettle();
  for (final value in [
    ProductStrings.productCode,
    ProductStrings.sellingUnits,
    ProductStrings.sellingPrice,
    ProductStrings.barcodeLabel,
    'CAM01',
    '12.000 đ',
    '0123456',
  ]) {
    expect(find.text(value), findsOneWidget);
  }
  await tester.ensureVisible(find.text(ProductStrings.restore));
  await tester.pumpAndSettle();
  await tester.tap(find.text(ProductStrings.restore));
  await tester.pumpAndSettle();
  await tester.tap(find.text(ProductStrings.cancel));
  await tester.pumpAndSettle();
  expect(adapter.productWrites, isEmpty);
  adapter.failRestore = true;
  await _confirmRestore(tester);
  expect(find.text(ProductStrings.restore), findsOneWidget);
  expect(find.byType(SnackBar), findsOneWidget);
  adapter.failRestore = false;
  await _confirmRestore(tester);
  expect(adapter.productWrites.last.data, {'is_active': true});
  expect(find.text(ProductStrings.emptyInactive), findsOneWidget);
  expect(find.text(ProductStrings.restored), findsOneWidget);
  await tester.tap(find.text(ProductStrings.selling));
  await tester.pumpAndSettle();
  expect(find.text('Nước cam'), findsOneWidget);
}

Future<void> _confirmRestore(WidgetTester tester) async {
  await tester.ensureVisible(find.text(ProductStrings.restore));
  await tester.pumpAndSettle();
  await tester.tap(find.text(ProductStrings.restore));
  await tester.pumpAndSettle();
  await tester.tap(
    find
        .descendant(
          of: find.byType(Dialog),
          matching: find.text(ProductStrings.restore),
        )
        .last,
  );
  await tester.pumpAndSettle();
}

Future<void> _testInactive(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'MANAGER');
  final productsLink = find.text(ManagerHomeStrings.opProducts);
  await tester.ensureVisible(productsLink);
  await tester.tap(productsLink);
  await tester.pumpAndSettle();
  expect(adapter.inactiveRequests, 0);
  final search = find.byType(TextField);
  final inactiveTab = find.text(ProductStrings.catalogInactive);
  final searchTop = tester.getTopLeft(search).dy;
  // The status switch sits above the search field.
  expect(searchTop, greaterThan(tester.getTopLeft(inactiveTab).dy));
  await tester.enterText(search, 'nước');
  await tester.tap(inactiveTab);
  await tester.pumpAndSettle();
  expect(tester.getTopLeft(search).dy, searchTop);
  expect(tester.widget<TextField>(search).controller?.text, 'nước');
  expect(adapter.inactiveRequests, 1);
  expect(find.text('Nước suối 500 ml'), findsNothing);
  expect(find.text(ProductStrings.add), findsNothing);
  for (final term in ['cam', 'CAM01', '0123456']) {
    await tester.enterText(find.byType(TextField), term);
    await tester.pumpAndSettle();
    expect(find.text('Nước cam'), findsOneWidget);
  }
  await tester.enterText(find.byType(TextField), '');
  await tester.tap(find.text(ProductStrings.selling));
  await tester.pumpAndSettle();
  expect(tester.getTopLeft(search).dy, searchTop);
  expect(find.text('Nước suối 500 ml'), findsOneWidget);
  expect(find.text('Nước cam'), findsNothing);
}

Future<void> _testManagerCatalogInventory(WidgetTester tester) async {
  await _openManagerCatalog(tester);
  expect(find.text('Nước suối 500 ml'), findsOneWidget);
  expect(tester.takeException(), isNull);
  final size = _expectWarehouseTabs(tester, StockStrings.tabProducts);

  for (final (action, result) in const [
    (StockStrings.batches, 'LO-001'),
    (ProductStrings.catalogMovements, '-2'),
    (ProductStrings.viewLowStock, StockStrings.limit),
  ]) {
    final link = find.text(action);
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppPages.dashboard);
    expect(find.text(result), findsOneWidget);
    if (action != ProductStrings.viewLowStock) {
      expect(_expectWarehouseTabs(tester, action), size);
    }
    expect(tester.takeException(), isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }
}

Future<void> _testWarehouseHeaders(WidgetTester tester) async {
  await _openManagerCatalog(tester);
  final layout = _warehouseHeaderLayout(tester, ProductStrings.products);
  final action = tester.widget<Text>(find.text(ProductStrings.createNew)).style;
  for (final (tab, title) in [
    (StockStrings.tabBatches, StockStrings.warehouseTitle),
    (StockStrings.tabProducts, ProductStrings.products),
    (StockStrings.tabMovements, StockStrings.movementsTitle),
  ]) {
    await tester.tap(_warehouseTab(tab));
    await tester.pumpAndSettle();
    expect(_warehouseHeaderLayout(tester, title), layout);
    if (tab == StockStrings.tabBatches) {
      expect(
        tester.widget<Text>(find.text(StockStrings.importBatchShort)).style,
        action,
      );
    }
  }
}

(Rect, Rect, Rect, TextStyle?) _warehouseHeaderLayout(
  WidgetTester tester,
  String title,
) {
  final header = find.byType(ManagerCatalogHeader);
  final back = find.descendant(
    of: header,
    matching: find.byType(ManagerBackButton),
  );
  final tabs = _warehouseTab(StockStrings.tabBatches);
  return (
    tester.getRect(header),
    tester.getRect(back),
    tester.getRect(tabs),
    tester
        .widget<Text>(find.descendant(of: header, matching: find.text(title)))
        .style,
  );
}

/// One of the underline tabs of the warehouse screens.
Finder _warehouseTab(String label) => find.descendant(
  of: find.byWidgetPredicate((widget) => widget is ManagerUnderlineTabs),
  matching: find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate(
      (widget) => widget is BaseButton && widget.selected != null,
    ),
  ),
);

Size _expectWarehouseTabs(WidgetTester tester, String selected) {
  final sizes = <Size>[];
  for (final label in [
    StockStrings.tabBatches,
    StockStrings.tabProducts,
    StockStrings.tabMovements,
  ]) {
    final tab = _warehouseTab(label);
    expect(tester.widget<BaseButton>(tab).selected, label == selected);
    expect(tester.getSize(tab).height, BaseButtonSize.secondary);
    sizes.add(tester.getSize(tab));
  }
  expect(
    sizes.every((size) => (size.width - sizes.first.width).abs() < 0.01),
    isTrue,
  );
  return sizes.first;
}

void _expectShiftBadgeAtTopRight(
  WidgetTester tester,
  String title,
  String label,
) {
  final row = find
      .ancestor(of: find.text(title), matching: find.byType(Row))
      .first;
  final badge = find
      .ancestor(of: find.text(label), matching: find.byType(DecoratedBox))
      .first;
  expect(tester.getTopRight(badge), tester.getTopRight(row));
}

Future<void> _cashierButtons(WidgetTester tester) async {
  await _openDashboard(
    tester,
    'CASHIER',
    responses: [
      (200, '{"shiftId":12,"openingCash":500000,"expectedCash":2587000}'),
    ],
  );
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  for (final size in _screenSizes) {
    for (final scale in _textScales) {
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpAndSettle();
      _expectShiftBadgeAtTopRight(
        tester,
        CashierStrings.drawer,
        CashierStrings.activeShift(12),
      );
      expect(find.text('2.587.000 ₫'), findsOneWidget);
      expect(
        tester.getCenter(find.text(CashierStrings.viewAll)).dy,
        closeTo(tester.getCenter(find.text(CashierStrings.recentOrders)).dy, 1),
      );
      _expectCashierActions(tester);
      expect(tester.takeException(), isNull);
    }
  }
}

void _expectCashierActions(WidgetTester tester) {
  for (final label in [CashierStrings.sellNow, StringValue.shiftClosingTitle]) {
    final text = find.text(label);
    final button = find.widgetWithText(BaseButton, label);
    final ink = find.descendant(of: button, matching: find.byType(Ink));
    final face = tester.widget<Ink>(ink).decoration as BoxDecoration;
    expect(face.boxShadow, isNull);
    expect(tester.getCenter(text).dy, closeTo(tester.getCenter(ink).dy, 0.5));
    expect(
      tester.widget<Text>(text).style?.fontSize,
      BaseTextStyles.button.fontSize,
    );
    expect(button.hitTestable(), findsOneWidget);
  }
}

Future<void> _testBaseButtonSize(WidgetTester tester) async {
  var taps = 0;
  await tester.pumpWidget(_buttonSamples(() => taps++));
  final normal = find.widgetWithText(FilledButton, StringValue.accountEdit);
  final larger = find.widgetWithText(FilledButton, ProductStrings.createNew);
  final secondary = find.widgetWithText(OutlinedButton, InvoiceStrings.cancel);
  expect(tester.getSize(normal).height, BaseButtonSize.primary);
  expect(tester.getSize(larger), const Size(160, 56));
  expect(
    tester.getSize(secondary).height,
    greaterThanOrEqualTo(BaseButtonSize.secondary),
  );
  expect(
    tester.getSize(find.byType(IconButton)),
    const Size.square(BaseButtonSize.icon),
  );
  for (final button in [normal, larger]) {
    final label = find.descendant(of: button, matching: find.byType(Text));
    expect(
      DefaultTextStyle.of(tester.element(label)).style.color,
      BaseColor.white,
    );
  }
  await tester.tap(larger);
  expect(taps, 1);
}

Future<void> _testHomeStyles(WidgetTester tester) async {
  await _openDashboard(tester, 'MANAGER');
  for (final title in [
    ManagerHomeStrings.chartTitle,
    ManagerHomeStrings.operationsTitle,
  ]) {
    final text = tester.widget<Text>(find.text(title));
    expect(text.style, BaseTextStyles.sectionTitle);
  }
  final scan = find.byTooltip(ManagerHomeStrings.navScanTooltip);
  final face = find.descendant(of: scan, matching: find.byType(Ink));
  final decoration = tester.widget<Ink>(face).decoration as BoxDecoration;
  expect(decoration.shape, BoxShape.circle);
  expect(decoration.color, BaseColor.chartActiveBar);
  expect(
    decoration.border,
    Border.all(color: BaseColor.tetGoldFabBorder, width: 2),
  );
  final bell = find.byTooltip(ManagerHomeStrings.notificationsTooltip);
  final bellInk = tester.widget<Ink>(
    find.descendant(of: bell, matching: find.byType(Ink)),
  );
  expect(
    (bellInk.decoration as BoxDecoration).color,
    BaseColor.tetGlassOverlay,
  );
  expect(decoration.boxShadow, isNull);
}

Future<void> _testFlatWarehouseControls(WidgetTester tester) async {
  await _openManagerCatalog(tester);
  await _checkManagerNavPaint(tester);
  for (final label in [
    StockStrings.tabBatches,
    StockStrings.tabProducts,
    StockStrings.tabMovements,
  ]) {
    await _expectPressPixels(tester, _warehouseTab(label));
  }
  await tester.tap(_warehouseTab(StockStrings.tabBatches));
  await tester.pumpAndSettle();
  for (final label in [
    StockStrings.due,
    StockStrings.expired,
    StockStrings.all,
  ]) {
    final tab = find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate(
        (widget) => widget is BaseButton && widget.selected != null,
      ),
    );
    _expectNoPointerFeedback(tester, tab);
    await _expectPressPixels(tester, tab);
    final gesture = await tester.startGesture(tester.getCenter(tab));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<BaseButton>(tab).selected, isTrue);
    final ink = find.descendant(of: tab, matching: find.byType(Ink));
    expect(
      (tester.widget<Ink>(ink).decoration as BoxDecoration?)?.boxShadow,
      isNull,
    );
  }
}

Future<void> _checkManagerNavPaint(WidgetTester tester) async {
  final nav = find.byType(ManagerBottomNav);
  for (final label in [
    ManagerHomeStrings.navHome,
    ManagerHomeStrings.navInventory,
    ManagerHomeStrings.navShiftsAndOrders,
    ManagerHomeStrings.navReports,
  ]) {
    final item = find.descendant(
      of: nav,
      matching: find.widgetWithText(BaseButton, label),
    );
    _expectNoPointerFeedback(tester, item);
    await _expectPressPixels(tester, item);
  }

  await _expectPressPixels(
    tester,
    find.byTooltip(ManagerHomeStrings.navScanTooltip),
  );
}

void _expectNoPointerFeedback(WidgetTester tester, Finder item) {
  final ink = find.descendant(of: item, matching: find.byType(InkWell));
  final surface = tester.widget<InkWell>(ink);
  expect(surface.splashFactory, NoSplash.splashFactory);
  final overlay = surface.overlayColor!;
  expect(overlay.resolve({WidgetState.pressed}), Colors.transparent);
  expect(overlay.resolve({WidgetState.hovered}), Colors.transparent);
  expect(overlay.resolve({WidgetState.focused}), isNot(Colors.transparent));
}

// Capture the control so animations elsewhere on the page do not affect the comparison.
Future<Uint8List> _paintedPixels(WidgetTester tester, Finder item) async {
  final box = tester.renderObject<RenderBox>(item);
  RenderObject? boundary = box;
  while (boundary != null && !boundary.isRepaintBoundary) {
    boundary = boundary.parent;
  }
  final layer = boundary!.debugLayer! as OffsetLayer;
  final origin = box.localToGlobal(Offset.zero, ancestor: boundary);
  final bytes = await tester.runAsync(() async {
    final image = await layer.toImage(origin & box.size);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      image.dispose();
    }
  });
  return bytes!;
}

Future<void> _expectPressPixels(
  WidgetTester tester,
  Finder item, {
  bool release = false,
}) async {
  await tester.pumpAndSettle();
  // Rasterization also lets asynchronous SVG decoding complete. Paint that frame first.
  await _paintedPixels(tester, item);
  await tester.pumpAndSettle();
  final initial = await _paintedPixels(tester, item);
  expect(
    initial.indexWhere((channel) => channel != 0),
    greaterThanOrEqualTo(0),
  );
  final gesture = await tester.startGesture(tester.getCenter(item));
  await tester.pump();
  for (final delay in [40, 160]) {
    await tester.pump(Duration(milliseconds: delay));
    final current = await _paintedPixels(tester, item);
    expect(
      listEquals(initial, current),
      isTrue,
      reason: 'Paint changed while holding $item after a ${delay}ms frame',
    );
  }
  if (release) {
    await gesture.up();
  } else {
    await gesture.cancel();
  }
  await tester.pumpAndSettle();
  expect(
    listEquals(initial, await _paintedPixels(tester, item)),
    isTrue,
    reason: 'Paint changed after ending the gesture on $item',
  );
}

List<Widget> _materialControls(VoidCallback tap) => [
  BaseButton(label: StringValue.accountEdit, onPressed: tap),
  BaseButton.secondary(label: InvoiceStrings.cancel, onPressed: tap),
  BaseButton.text(label: ProductStrings.createNew, onPressed: tap),
  BaseButton.icon(
    label: InvoiceStrings.clear,
    icon: Icons.close,
    onPressed: tap,
  ),
  InkWell(onTap: tap, child: const Text(StockStrings.all)),
  ChoiceChip(
    label: const Text(StockStrings.due),
    selected: false,
    onSelected: (_) {},
  ),
  SegmentedButton<bool>(
    segments: const [
      ButtonSegment(value: false, label: Text(StockStrings.all)),
      ButtonSegment(value: true, label: Text(StockStrings.expired)),
    ],
    selected: const {false},
    onSelectionChanged: (_) {},
  ),
];

Future<void> _testMaterialPressPixels(WidgetTester tester) async {
  final controls = _materialControls(() {});
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: Column(children: controls)),
    ),
  );
  for (final control in controls) {
    final target = control is SegmentedButton<bool>
        ? find.text(StockStrings.expired)
        : find.byWidget(control);
    await _expectPressPixels(tester, target, release: true);
  }
}

Future<void> _testLocalButtonColors(WidgetTester tester) async {
  final labels = {false: StockStrings.all, true: StockStrings.expired};
  var taps = 0;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        appBar: BaseAppBar.section(
          title: StockStrings.tabProducts,
          onBack: () => taps++,
        ),
        body: BaseSegments<bool>(
          selected: false,
          labels: labels,
          onChanged: (_) => taps++,
        ),
      ),
    ),
  );
  await _expectPressPixels(tester, find.byType(IconButton), release: true);
  for (final label in labels.values) {
    await _expectPressPixels(
      tester,
      find.widgetWithText(TextButton, label),
      release: true,
    );
  }
  expect(taps, 3);
}

Future<void> _testButtonFeedback(WidgetTester tester) async {
  var taps = 0;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Center(
          child: ManagerProductTab(
            label: StockStrings.tabProducts,
            onPressed: () => taps++,
          ),
        ),
      ),
    ),
  );
  final tab = find.byType(ManagerProductTab);
  _expectNoPointerFeedback(tester, tab);
  await _expectPressPixels(tester, tab);
  await tester.tap(tab, kind: PointerDeviceKind.mouse);
  expect(taps, 1);
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.pump();
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  expect(taps, 2);
}

Widget _buttonSamples(VoidCallback onPressed) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: Column(
      children: [
        BaseButton(label: StringValue.accountEdit, onPressed: onPressed),
        BaseButton(
          label: ProductStrings.createNew,
          height: 56,
          width: 160,
          onPressed: onPressed,
        ),
        const BaseButton.secondary(
          label: InvoiceStrings.cancel,
          onPressed: null,
        ),
        BaseButton.icon(
          label: InvoiceStrings.clear,
          icon: Icons.close,
          onPressed: onPressed,
        ),
      ],
    ),
  ),
);

Future<void> _testCompactButtonTarget(WidgetTester tester) async {
  var taps = 0;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 114,
            child: ManagerProductTab(
              label: StockStrings.tabBatches,
              onPressed: () => taps++,
            ),
          ),
        ),
      ),
    ),
  );
  final tab = find.byType(ManagerProductTab);
  final ink = find.descendant(of: tab, matching: find.byType(Ink));
  final face = tester.getRect(ink);
  final target = tester.getRect(tab);
  expect(face.height, BaseButtonSize.compact);
  expect(target.height, BaseButtonSize.secondary);
  expect(target.center, face.center);
  await tester.tapAt(Offset(target.center.dx, target.top + 1));
  expect(taps, 1);
}

Future<void> _testManagerCatalogLargeText(WidgetTester tester) async {
  await _openManagerCatalog(tester);
  tester.platformDispatcher.textScaleFactorTestValue = 1.8;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpAndSettle();
  expect(find.text(ProductStrings.createNew).hitTestable(), findsOneWidget);
  final product = find.text('Nước suối 500 ml');
  await tester.scrollUntilVisible(
    product,
    120,
    scrollable: find.descendant(
      of: find.byType(CustomScrollView),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(product.hitTestable(), findsOneWidget);
  expect(tester.takeException(), isNull);
}

Future<void> _openManagerCatalog(WidgetTester tester) async {
  await _openDashboard(tester, 'MANAGER');
  await _openManagerProductShortcut(tester);
}

Future<void> _openManagerProductShortcut(WidgetTester tester) async {
  final products = find.descendant(
    of: find.byType(ManagerHomeView),
    matching: find.text(ManagerHomeStrings.opProducts),
  );
  await tester.ensureVisible(products);
  await tester.tap(products);
  await tester.pumpAndSettle();
}

Future<void> _testManagerCatalogTabLifecycle(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'MANAGER');
  final bar = find.byType(ManagerBottomNav);
  final barElement = tester.element(bar);
  await _openManagerProductShortcut(tester);
  final catalog = find.byType(CatalogPage);
  final products = tester.widget<CatalogPage>(catalog).controller;
  await tester.enterText(find.byType(TextField), 'NUOC500');
  await tester.pumpAndSettle();

  for (var visit = 0; visit < 3; visit++) {
    await tester.tap(find.text(ManagerHomeStrings.navHome));
    await tester.pumpAndSettle();
    await _openManagerProductShortcut(tester);
    expect(tester.element(bar), same(barElement));
    expect(tester.widget<CatalogPage>(catalog).controller, same(products));
    expect(find.text('NUOC500'), findsOneWidget);
    expect(find.text('Nước suối 500 ml'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  expect(adapter.activeProductRequests, 2);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  expect(products.isClosed, isTrue);
}

Future<void> _testShiftRefresh(
  WidgetTester tester,
  _LoginAdapter api,
  String? status,
) async {
  final nav = find.byType(ManagerBottomNav);
  final element = tester.element(nav);
  for (final code in [500, 200]) {
    final response = await _beginShiftRefresh(tester, api);
    final request = api.shiftListRequests.last;
    expect(request.uri.queryParameters['status'], status);
    expect(
      request.uri.path,
      status == null
          ? StringValue.apiPendingShiftsPath
          : StringValue.apiShiftHistoryPath,
    );
    response.complete(
      api._jsonResponse(
        code,
        code != 200
            ? '{}'
            : status == null
            ? '[]'
            : _emptyShiftPage,
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(BaseSkeleton), findsNothing);
    expect(tester.element(nav), same(element));
    expect(nav.hitTestable(), findsOneWidget);
    _expectShiftRefreshResult(status, code);
  }
  expect(tester.takeException(), isNull);
}

void _expectShiftRefreshResult(String? status, int code) {
  final retry = status == null
      ? StringValue.shiftReloadPending
      : StringValue.dashboardRetry;
  final empty = status == null
      ? StringValue.shiftPendingEmpty
      : StringValue.shiftHistoryEmpty;
  expect(find.text(code == 500 ? retry : empty), findsOneWidget);
}

Future<Completer<ResponseBody>> _beginShiftRefresh(
  WidgetTester tester,
  _LoginAdapter api,
) async {
  final response = Completer<ResponseBody>();
  api.shiftListResponse = response.future;
  final calls = api.shiftListRequests.length;
  final scroll = find.descendant(
    of: find.byType(ManagerShiftHubView),
    matching: find.byType(SingleChildScrollView),
  );
  final scrollable = find.descendant(
    of: scroll,
    matching: find.byType(Scrollable),
  );
  tester.state<ScrollableState>(scrollable).position.jumpTo(0);
  await tester.pumpAndSettle();
  final gesture = await tester.startGesture(
    tester.getTopLeft(scroll) + const Offset(20, 30),
  );
  await gesture.moveBy(const Offset(0, 200));
  await tester.pump();
  await gesture.moveBy(const Offset(0, 200));
  await tester.pump();
  await gesture.up();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump();
  expect(api.shiftListRequests, hasLength(calls + 1));
  expect(find.byType(BaseSkeleton), findsWidgets);
  return response;
}

const _emptyShiftPage = '{"rows":[],"page":1,"pageSize":20,"hasMore":false}';

Future<void> _testManagerInvoiceTab(WidgetTester tester) async {
  await _tapManagerTab(tester, ManagerHomeStrings.navShiftsAndOrders);
  await tester.pumpAndSettle();
  final nav = find.byType(ManagerBottomNav);
  final element = tester.element(nav);
  await tester.tap(find.text(ManagerShiftStrings.invoicesTab));
  await tester.pumpAndSettle();
  expect(nav.hitTestable(), findsOneWidget);
  expect(tester.element(nav), same(element));
  expect(
    tester.widget<ManagerBottomNav>(nav).selected,
    DashboardDestination.shifts,
  );
  expect(find.text('ORD42'), findsOneWidget);
  await _tapManagerTab(tester, ManagerHomeStrings.navReports);
  await tester.pumpAndSettle();
  await _tapManagerTab(tester, ManagerHomeStrings.navShiftsAndOrders);
  await tester.pumpAndSettle();
  expect(find.text('ORD42'), findsOneWidget);
  await tester.tap(find.text(ManagerShiftStrings.shiftsTab));
  await tester.pumpAndSettle();
  expect(find.text(ManagerShiftStrings.invoicesTab), findsOneWidget);
  expect(find.text('ORD42'), findsNothing);
  await tester.tap(find.text(ManagerShiftStrings.invoicesTab));
  await tester.pumpAndSettle();
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  expect(find.text('ORD42'), findsNothing);
  expect(
    tester.widget<ManagerBottomNav>(nav).selected,
    DashboardDestination.shifts,
  );
  expect(tester.takeException(), isNull);
}

Future<void> _testManagerTabs(WidgetTester tester) async {
  final adapter = await _openDashboard(
    tester,
    'MANAGER',
    responses: const [(200, 'null'), (200, 'null')],
  );
  final nav = find.byType(ManagerBottomNav);
  final element = tester.element(nav);
  for (final (tab, content, destination) in const [
    (
      ManagerHomeStrings.navInventory,
      StockStrings.batches,
      DashboardDestination.inventory,
    ),
    (
      ManagerHomeStrings.navShiftsAndOrders,
      ManagerShiftStrings.hubTitle,
      DashboardDestination.shifts,
    ),
    (
      ManagerHomeStrings.navReports,
      ReportStrings.business,
      DashboardDestination.reports,
    ),
    (
      ManagerHomeStrings.navHome,
      ManagerHomeStrings.todayRevenue,
      DashboardDestination.overview,
    ),
  ]) {
    await _tapManagerTab(tester, tab);
    await tester.pumpAndSettle();
    expect(tester.element(nav), same(element));
    expect(tester.widget<ManagerBottomNav>(nav).selected, destination);
    expect(find.text(content).hitTestable(), findsOneWidget);
  }
  await _tapManagerTab(tester, ManagerHomeStrings.navReports);
  await tester.pumpAndSettle();
  expect(adapter.reports, hasLength(2));
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  expect(
    tester.widget<ManagerBottomNav>(nav).selected,
    DashboardDestination.overview,
  );
  expect(tester.takeException(), isNull);
}

Future<void> _tapManagerTab(WidgetTester tester, String label) => tester.tap(
  find.descendant(
    of: find.byType(ManagerBottomNav),
    matching: find.text(label),
  ),
);

Future<void> _retryReport(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'ADMIN');
  adapter.recentSales = true;
  adapter.failReport = true;
  await tester.tap(find.text(StringValue.dashboardReports).last);
  await tester.pumpAndSettle();
  expect(find.text(StringValue.apiServerError), findsOneWidget);
  adapter.failReport = false;
  await tester.tap(find.text(StringValue.dashboardRetry));
  await tester.pumpAndSettle();
  expect(find.text('30.000 ₫'), findsOneWidget);
  await tester.tap(find.text(ManagerInvoiceStrings.byGroup(ReportStrings.day)));
  await tester.pumpAndSettle();
  expect(adapter.reports, hasLength(2));
}

Future<void> _testReport(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'ADMIN');
  adapter.recentSales = true;
  final action = find.text(StringValue.dashboardViewReport);
  await tester.ensureVisible(action);
  await tester.tap(action);
  await tester.pumpAndSettle();
  expect(adapter.reports.single['groupBy'], 'day');
  expect(find.text('30.000 ₫'), findsOneWidget);
  final today = vietnamToday();
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  await tester.tap(find.text(reportDate(yesterday).substring(0, 5)));
  await tester.pumpAndSettle();
  expect(find.text('25.000 ₫'), findsOneWidget);
  expect(find.text(ReportStrings.missing(1)), findsOneWidget);
  await tester.tap(
    find.text(ManagerInvoiceStrings.byGroup(ReportStrings.shift)),
  );
  await tester.pumpAndSettle();
  expect(adapter.reports.last['groupBy'], 'shift');
  expect(adapter.reports.last, contains('from'));
  expect(find.text(ReportStrings.empty), findsOneWidget);
}

Future<void> _testProductReadOnly(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'CASHIER');
  final bar = find.byType(BaseBottomNavigation, skipOffstage: false);
  final original = tester.element(bar);
  await tester.ensureVisible(find.text(StringValue.dashboardCatalog));
  await tester.tap(find.text(StringValue.dashboardCatalog));
  await tester.pumpAndSettle();
  _checkReadOnlyCatalog();
  expect(adapter.inactiveRequests, 0);
  await tester.enterText(find.byType(TextField), 'missing');
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pumpAndSettle();
  expect(find.text(ProductStrings.noResults), findsOneWidget);
  await tester.enterText(find.byType(TextField), '8931234567890');
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Nước suối 500 ml'));
  await tester.pumpAndSettle();
  expect(find.text(ProductStrings.saveDetails), findsNothing);
  expect(find.text(ProductStrings.deactivate), findsNothing);
  _checkReadOnlyDetail();
  expect(find.byType(BaseBottomNavigation), findsNothing);
  expect(tester.element(bar), same(original));
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  expect(find.byType(CatalogPage), findsOneWidget);
  expect(find.text('8931234567890'), findsWidgets);
  expect(tester.element(find.byType(BaseBottomNavigation)), same(original));
  await tester.tap(find.text(SalesStrings.home));
  await tester.pumpAndSettle();
  expect(find.byType(CashierHomeView), findsOneWidget);
  expect(tester.element(bar), same(original));

  Get.toNamed<void>(AppPages.inventoryImport);
  await tester.pumpAndSettle();
  expect(find.byType(InventoryImportPage), findsNothing);
  expect(adapter.productWrites, isEmpty);
}

void _checkReadOnlyCatalog() {
  final catalog = find.byType(SharedCatalogView);
  expect(catalog, findsOneWidget);
  expect(find.byType(ManagerBottomNav), findsNothing);
  expect(
    find.descendant(of: catalog, matching: find.byTooltip(ProductStrings.scan)),
    findsOneWidget,
  );
  expect(find.text('10.000 ${ProductStrings.currency}'), findsOneWidget);
  for (final label in [
    ProductStrings.inactive,
    ProductStrings.catalogInactive,
    ProductStrings.createNew,
    StockStrings.batches,
    ProductStrings.catalogMovements,
    ProductStrings.viewLowStock,
  ]) {
    expect(find.text(label), findsNothing);
  }
}

void _checkReadOnlyDetail() {
  expect(find.text(ProductStrings.detail), findsOneWidget);
  expect(find.text(ProductStrings.baseUnit), findsOneWidget);
  expect(find.text('8931234567890'), findsOneWidget);
  for (final label in [
    ProductStrings.edit,
    ProductStrings.addUnit,
    ProductStrings.stopBusiness,
    ProductStrings.viewBatches,
    ProductStrings.importMoreBatch,
    ProductStrings.lowStockThreshold,
  ]) {
    expect(find.text(label), findsNothing);
  }
}

Future<void> _testProductManagement(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'MANAGER');
  tester.view.physicalSize = const Size(390, 850);
  await tester.pumpAndSettle();
  await tester.tap(find.text(ManagerHomeStrings.opProducts));
  await tester.pumpAndSettle();
  expect(find.byType(SharedCatalogView), findsOneWidget);
  await tester.tap(find.text('Nước suối 500 ml'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('chai'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip(ProductStrings.removeBarcode));
  await tester.tap(find.text(ProductStrings.saveUnit));
  await _agree(tester);
  await tester.pumpAndSettle();
  expect(find.textContaining(ProductStrings.noBarcode), findsOneWidget);
  expect(find.byType(ManagerBottomNav), findsNothing);
  expect(adapter.productWrites.single.data, {'barcode': null});

  await tester.pageBack();
  await tester.pumpAndSettle();
  await _tapManagerTab(tester, ManagerHomeStrings.navHome);
  await tester.pumpAndSettle();
  adapter.includeImportPack = true;
  await tester.tap(find.text(ManagerHomeStrings.opImport));
  await tester.pumpAndSettle();
  await _submitTestBatch(tester);
  expect(adapter.productWrites.last.data, {
    'productId': 1,
    'batchCode': 'LO-002',
    'qty': 12,
    'importPrice': 8000,
  });
}

Future<void> _testManagerFieldErrorReset(WidgetTester tester) async {
  await _openDashboard(tester, 'MANAGER');
  tester.view.physicalSize = const Size(390, 850);
  await tester.pumpAndSettle();
  await tester.tap(find.text(ManagerHomeStrings.opProducts));
  await tester.pumpAndSettle();
  await tester.tap(find.text(ProductStrings.createNew));
  await tester.pumpAndSettle();

  final baseUnitField = find.byType(TextFormField).at(2);
  await tester.enterText(baseUnitField, '7');
  final priceField = find.byType(TextFormField).last;
  await tester.ensureVisible(priceField);
  await tester.enterText(priceField, '10000');
  await tester.pumpAndSettle();
  expect(find.text('10.000'), findsOneWidget);

  final submitBtn = find.text(ProductStrings.createProduct).last;
  await tester.ensureVisible(submitBtn);
  await tester.tap(submitBtn);
  await tester.pumpAndSettle();
  expect(find.text(ProductStrings.required), findsWidgets);
  expect(find.text(ProductStrings.unitNameNumericError), findsOneWidget);

  await tester.ensureVisible(baseUnitField);
  await tester.tap(baseUnitField);
  await tester.pumpAndSettle();
  expect(find.text(ProductStrings.unitNameNumericError), findsNothing);
  expect(find.text('7'), findsOneWidget);

  await tester.ensureVisible(submitBtn);
  await tester.tap(submitBtn);
  await tester.pumpAndSettle();
  expect(find.text(ProductStrings.unitNameNumericError), findsOneWidget);
}

Future<void> _testImportRequiredErrors(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'MANAGER');
  tester.view.physicalSize = const Size(390, 850);
  Get.toNamed<void>(AppPages.inventoryImport);
  await tester.pumpAndSettle();

  Future<void> tap(Finder field) async {
    await tester.ensureVisible(field);
    await tester.tap(field);
    await tester.pumpAndSettle();
  }

  final required = find.text(ProductStrings.required);
  final productError = find.text(ProductStrings.selectImportProductError);
  final expiryError = find.text(ProductStrings.expiryRequired);
  final confirm = find.text(ProductStrings.confirmImport);
  await tap(confirm);
  expect(required, findsNWidgets(3));
  for (final error in [productError, expiryError]) {
    expect(tester.widget<Text>(error).style?.color, BaseColor.tetRedIcon);
  }

  for (final (index, label) in [
    ProductStrings.quantity,
    ProductStrings.pricePerImportUnit,
    StockStrings.batchCode,
  ].indexed) {
    await tap(_productInput(label));
    expect(required, findsNWidgets(2 - index));
  }

  await tap(confirm);
  expect(required, findsNWidgets(3));
  await tap(find.byTooltip(ProductStrings.expiryDate));
  await tap(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.text('Cancel'),
    ),
  );
  expect(expiryError, findsNothing);
  expect(productError, findsOneWidget);

  await tap(find.text(ProductStrings.chooseProduct));
  await tester.pageBack();
  await tester.pumpAndSettle();
  expect(productError, findsNothing);
  expect(required, findsNWidgets(3));
  expect(adapter.productWrites, isEmpty);
}

Future<void> _submitTestBatch(WidgetTester tester) async {
  await tester.tap(find.text(ProductStrings.chooseProduct));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Nước suối 500 ml').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('chai').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Lốc 6').last);
  await tester.pumpAndSettle();
  await tester.enterText(_productInput(StockStrings.batchCode), ' LO-001 ');
  await tester.enterText(_productInput(ProductStrings.quantity), '2');
  await tester.enterText(
    _productInput(ProductStrings.pricePerImportUnit),
    '48.000',
  );
  await _checkDateFocus(tester, ProductStrings.expiryDate);
  await tester.tap(find.text(ProductStrings.undatedBatch));
  await tester.pumpAndSettle();
  expect(find.text('+12 chai'), findsOneWidget);
  expect(find.text('96.000 đ'), findsOneWidget);
  final confirm = find.text(ProductStrings.confirmImport);
  await tester.ensureVisible(confirm);
  await tester.tap(confirm);
  await _agree(tester);
  expect(find.text(ProductStrings.duplicateBatchCode), findsOneWidget);
  final useCode = find.text(ProductStrings.suggestedBatchCode('LO-002'));
  await tester.ensureVisible(useCode);
  await tester.tap(useCode);
  await tester.pumpAndSettle();
  expect(find.text(ProductStrings.duplicateBatchCode), findsNothing);
  await tester.ensureVisible(confirm);
  await tester.tap(confirm);
  await _agree(tester);
  expect(find.text(ProductStrings.importResult), findsOneWidget);
  expect(find.text('+12 chai'), findsOneWidget);
  expect(find.text('17 chai'), findsOneWidget);
  await tester.tap(find.text(StockStrings.overviewAction));
  await tester.pumpAndSettle();
  expect(find.byType(DashboardPage), findsOneWidget);
  expect(find.byType(InventoryImportPage), findsNothing);
}

Future<void> _checkDateFocus(WidgetTester tester, String label) async {
  await tester.showKeyboard(_productInput(ProductStrings.pricePerImportUnit));
  final calendar = find.byTooltip(label);
  await tester.ensureVisible(calendar);
  await tester.pumpAndSettle();
  await tester.tap(calendar);
  await tester.pumpAndSettle();
  await tester.tap(find.text('15'));
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
  expect(tester.testTextInput.isVisible, isFalse);
}

Future<void> _testCreateProduct(WidgetTester tester) async {
  final adapter = await _openDashboard(tester, 'ADMIN');
  tester.view.physicalSize = const Size(390, 850);
  await tester.pumpAndSettle();
  await tester.tap(find.text(StringValue.dashboardCatalog).last);
  await tester.pumpAndSettle();
  expect(find.byType(SharedCatalogView), findsOneWidget);
  await tester.tap(find.text(ProductStrings.createNew));
  await tester.pumpAndSettle();
  await tester.enterText(_productInput(ProductStrings.name), 'Trà đào');
  await tester.enterText(_productInput(ProductStrings.skuLabel), 'NUOC500');
  await tester.enterText(_productInput(ProductStrings.baseUnit), 'chai');
  await tester.enterText(_productInput(ProductStrings.unitName), 'chai');
  await tester.enterText(_productInput(ProductStrings.price), '15.000,50');
  await _simulateScan(tester);
  await _submitProduct(tester);
  await tester.pumpAndSettle();
  final duplicate = find.text('SKU đã tồn tại');
  expect(
    find.descendant(of: find.byType(SnackBar), matching: duplicate),
    findsOneWidget,
  );
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
  expect(duplicate, findsOneWidget);
  expect(find.text('Trà đào'), findsOneWidget);

  await tester.enterText(_productInput(ProductStrings.skuLabel), 'TRA450');
  await _submitProduct(tester);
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
        'barcode': '0012345678905',
      },
    ],
  });
}

Future<void> _simulateScan(WidgetTester tester) async {
  final scan = find.byTooltip(ProductStrings.scan);
  await tester.ensureVisible(scan);
  await tester.pumpAndSettle();
  final navigator = Navigator.of(tester.element(scan));
  await tester.tap(scan);
  // Return the scanner result before the platform camera is built.
  navigator.pop('0012345678905');
  await tester.pumpAndSettle();
  expect(find.text('0012345678905'), findsOneWidget);
}

Future<void> _submitProduct(WidgetTester tester) async {
  final button = find.text(ProductStrings.createProduct).last;
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
}

Finder _productInput(String label) => find.descendant(
  of: find.widgetWithText(
    find.byType(ManagerProductField).evaluate().isEmpty
        ? ProductField
        : ManagerProductField,
    label,
  ),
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
  final bar = tester.widget<BaseAppBar>(find.byType(BaseAppBar));
  expect(bar.centerTitle, isFalse);
  expect(bar.backgroundColor, BaseColor.canvas);
  expect(bar.scrolledUnderElevation, 0);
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
  await _agree(tester);
  await _finishTransition(tester);

  expect(Get.find<AuthService>().getToken(), isNull);
  expect(Get.find<AuthService>().isLoggedIn, isFalse);
  expect(find.byType(LoginPage), findsOneWidget);
  expect(find.byType(DashboardPage), findsNothing);
  expect(find.byTooltip(StringValue.accountMenu), findsNothing);
  expect(Get.key.currentState?.canPop(), isFalse);
  expect(tester.takeException(), isNull);
}

Future<void> _shortPull(WidgetTester tester) async {
  final api = await _openDashboard(
    tester,
    'CASHIER',
    responses: List.filled(2, (200, 'null')),
  );
  tester.view.padding = const FakeViewPadding(top: 44);
  addTearDown(tester.view.resetPadding);
  await tester.pumpAndSettle();
  final scroll = _cashierScroll;
  await tester.drag(scroll, const Offset(0, 40));
  await tester.pumpAndSettle();
  expect(api.shiftCalls, 1);
  await tester.fling(scroll, const Offset(0, 320), 1000);
  for (var frame = 0; frame < 11; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  final spinner = find.byType(RefreshProgressIndicator);
  expect(api.shiftCalls, 2);
  expect(tester.getTopLeft(spinner).dy, greaterThanOrEqualTo(44));
  await tester.pumpAndSettle();
  expect(spinner, findsNothing);
}

Finder get _cashierScroll => find
    .descendant(
      of: find.byType(CashierHomeView),
      matching: find.byType(SingleChildScrollView),
    )
    .first;

/// The spinner floats over the page, so the hero stays where it was.
Future<void> _pullCashierHome(WidgetTester tester) async {
  final backdrop = find.byKey(BaseHeroPage.backdropKey);
  final initial = tester.getRect(backdrop);
  await tester.fling(_cashierScroll, const Offset(0, 320), 1000);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 200));
  expect(tester.getRect(backdrop), initial);
  final spinner = find.byType(RefreshProgressIndicator);
  expect(spinner, findsOneWidget);
  expect(tester.getCenter(spinner).dx, closeTo(initial.center.dx, 0.5));
}

Future<void> _statusIconsFollowContent(WidgetTester tester) async {
  await _openDashboard(tester, 'MANAGER');
  tester.view.padding = const FakeViewPadding(top: 44);
  addTearDown(tester.view.resetPadding);
  await tester.pumpAndSettle();
  final page = find.byType(BaseHeroPage);
  final scroll = tester.widget<SingleChildScrollView>(
    find
        .descendant(of: page, matching: find.byType(SingleChildScrollView))
        .first,
  );
  final region = find.descendant(
    of: page,
    matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
  );
  for (final offset in [0.0, 120.0, 0.0]) {
    scroll.controller!.jumpTo(offset);
    await tester.pump();
    final style = tester
        .widget<AnnotatedRegion<SystemUiOverlayStyle>>(region.first)
        .value;
    expect(
      style.statusBarIconBrightness,
      offset > 0 ? Brightness.dark : Brightness.light,
    );
  }
}

Future<void> _heroScrollsWithCard(WidgetTester tester) async {
  await _openDashboard(tester, 'CASHIER');
  tester.view.padding = const FakeViewPadding(top: 44);
  addTearDown(tester.view.resetPadding);
  for (final size in _screenSizes) {
    tester.view.physicalSize = size;
    await tester.pumpAndSettle();
    final backdrop = find.byKey(BaseHeroPage.backdropKey);
    final card = find.text(StringValue.dashboardShiftClosed);
    final gap = tester.getTopLeft(card).dy - tester.getTopLeft(backdrop).dy;
    await tester.drag(_cashierScroll, const Offset(0, -60));
    await tester.pumpAndSettle();
    final moved = tester.getTopLeft(card).dy - tester.getTopLeft(backdrop).dy;
    expect(moved, closeTo(gap, 0.01));
    await tester.drag(_cashierScroll, const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }
}

Future<void> _cashierRecovery(WidgetTester tester) async {
  final api = await _openDashboard(
    tester,
    'CASHIER',
    responses: [(200, 'null'), (200, '{"shiftId":7}')],
    profileResponse: (500, '{}'),
  );
  tester.view.physicalSize = const Size(430, 932);
  await tester.pumpAndSettle();
  api.offline = true;
  await _pullCashierHome(tester);
  await tester.pumpAndSettle();
  expect(find.text(StringValue.dashboardRetry), findsOneWidget);
  api.offline = false;
  api.profileResponse = (200, '{"fullName":"Mai Anh"}');
  final orders = Completer<void>();
  api.ordersReady = orders.future;
  await _pullCashierHome(tester);
  await tester.pump(const Duration(seconds: 1));
  expect(find.byType(BaseSkeleton), findsWidgets);
  expect(find.byType(RefreshProgressIndicator), findsOneWidget);
  await _pullCashierHome(tester);
  orders.complete();
  await tester.pumpAndSettle();
  expect(api.orderQueries, hasLength(1));
  expect(api.profileCalls, 3);
  expect(api.shiftCalls, 2);
  expect(find.text('Mai Anh'), findsOneWidget);
  expect(find.text('ORD42'), findsOneWidget);
  expect(find.text(StringValue.dashboardRetry), findsNothing);
  expect(find.byType(RefreshProgressIndicator), findsNothing);
}

Future<void> _cashierRefreshSizes(WidgetTester tester) async {
  final count = _screenSizes.length * _textScales.length + 1;
  final api = await _openDashboard(
    tester,
    'CASHIER',
    responses: List.filled(count, (200, 'null')),
  );
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  for (final size in _screenSizes) {
    for (final scale in _textScales) {
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpAndSettle();
      await _pullCashierHome(tester);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(StringValue.dashboardShiftClosed), findsOneWidget);
      _expectShiftBadgeAtTopRight(
        tester,
        StringValue.dashboardShiftCard,
        StringValue.dashboardShiftClosed,
      );
    }
  }
  expect(api.shiftCalls, count);
  expect(api.profileCalls, count);
}

Future<void> _testCashier(WidgetTester tester) async {
  await _prepareSalesStorage(tester);
  final adapter = await _openDashboard(
    tester,
    'CASHIER',
    responses: [
      (500, '{}'),
      (200, '{"shiftId":1,"openingCash":500000,"expectedCash":"2587000.00"}'),
      (200, _openSalesShift),
    ],
  );
  expect(find.text(StringValue.dashboardSales), findsNWidgets(2));
  expect(find.text(StringValue.dashboardCatalog), findsOneWidget);
  expect(find.text(StringValue.dashboardShifts), findsOneWidget);
  expect(find.byTooltip(StringValue.accountMenu), findsNothing);
  expect(find.text(SalesStrings.profile), findsOneWidget);
  expect(find.text(StringValue.dashboardImport), findsNothing);
  expect(find.text(StringValue.dashboardReports), findsNothing);
  expect(find.text(StringValue.dashboardShiftClosed), findsNothing);
  expect(adapter.shiftCalls, 1);

  await tester.tap(find.widgetWithText(BaseButton, StringValue.dashboardRetry));
  await tester.pumpAndSettle();
  expect(adapter.shiftCalls, 2);
  expect(find.text(CashierStrings.activeShift(1)), findsOneWidget);
  expect(find.text('2.587.000 ₫'), findsOneWidget);
  expect(find.text(CashierStrings.cashChange('+2.087.000 ₫')), findsOneWidget);
  await tester.tap(find.widgetWithText(BaseButton, CashierStrings.sellNow));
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
  expect(find.text(StringValue.employees), findsOneWidget);
  await tester.tap(find.text(StringValue.employeeAccountTitle));
  await tester.pumpAndSettle();
  expect(find.byType(EmployeeAccountPage), findsOneWidget);
  expect(find.text(StringValue.employeeAccountTitle), findsOneWidget);
  final submit = find.text(StringValue.employeeAccountSubmit);
  final fields = find.byType(EditableText);
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pumpAndSettle();
  expect(find.text(StringValue.loginUsernameRequired), findsOneWidget);
  expect(find.text(StringValue.loginPasswordRequired), findsOneWidget);
  expect(adapter.employeeRequests, isEmpty);

  await tester.enterText(fields.at(1), '  new_staff  ');
  await tester.enterText(fields.last, List.filled(25, 'ệ').join());
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pumpAndSettle();
  expect(find.text(StringValue.employeePasswordTooLong), findsOneWidget);
  expect(adapter.employeeRequests, isEmpty);

  await tester.enterText(fields.last, ' matkhau ');
  await tester.tap(find.byTooltip(StringValue.loginShowPassword));
  await tester.pumpAndSettle();
  expect(tester.widget<EditableText>(fields.last).obscureText, isFalse);
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await _agree(tester);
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
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await _agree(tester);

  expect(adapter.employeeRequests, hasLength(2));
  expect(adapter.employeeRequests.last, {
    'username': 'new_manager',
    'password': ' matkhau ',
    'fullName': 'Nguyễn Văn An',
    'role': 'MANAGER',
  });
  expect(find.byType(EmployeeAccountPage), findsNothing);
  expect(find.text(StringValue.employees), findsOneWidget);
  expect(find.text(StringValue.employeeAccountSuccess), findsOneWidget);
  expect(Get.find<AuthService>().getToken()?.user?.role, 'ADMIN');
  expect(tester.takeException(), isNull);
}

LoginResponse _expiredSession() => LoginResponse(
  accessToken: _expiredAccessToken,
  refreshToken: 'test-refresh',
  user: User(id: 1, role: 'ADMIN'),
);

List<String> _mockRotation(List<int> responses) {
  final dio = BaseApi().dio;
  final paths = <String>[];
  final mock = InterceptorsWrapper(
    onRequest: (o, h) {
      paths.add(o.path);
      if (o.path == StringValue.apiCurrentShiftPath) {
        return h.resolve(Response(requestOptions: o, statusCode: 200));
      }
      final code = responses.removeAt(0);
      final response = Response(
        requestOptions: o,
        statusCode: code,
        data: {'accessToken': _testAccessToken, 'refreshToken': 'rotated'},
      );
      if (code == 200) return h.resolve(response);
      h.reject(DioException(requestOptions: o, response: response), true);
    },
  );
  dio.interceptors.add(mock);
  addTearDown(() => dio.interceptors.remove(mock));
  return paths;
}

Future<void> _testRotationLifecycle(WidgetTester tester) async {
  final auth = _TestAuthService()
    ..saved = _expiredSession()
    ..isLoggedIn = true;
  Get.put<AuthService>(auth);
  registerSessionGuard(auth);
  addTearDown(() => Get.reset());
  final guard = Get.find<SessionGuard>();
  addTearDown(() => tester.binding.removeObserver(guard));
  final paths = _mockRotation([200, 401]);
  await _finishSplash(tester);
  expect(paths.first, StringValue.apiRefreshPath);
  expect(auth.accessToken, _testAccessToken);
  expect(find.byType(DashboardPage), findsOneWidget);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  auth.saved = _expiredSession();
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpAndSettle();
  expect(
    paths.where((path) => path == StringValue.apiRefreshPath),
    hasLength(2),
  );
  await _confirmSessionExpiry(tester);
}

Future<void> _testRejectedRotation(WidgetTester tester) async {
  await _openDashboard(tester, 'ADMIN');
  final auth = Get.find<AuthService>() as _TestAuthService;
  auth.saved = _expiredSession();
  final paths = _mockRotation([401]);
  await _sendProtectedRequests(tester, statusCode: 401);
  expect(paths, [StringValue.apiRefreshPath]);
  await _confirmSessionExpiry(tester);
}

Future<void> _testRefreshStartup(WidgetTester tester) async {
  final auth = _TestAuthService()..saved = _expiredSession();
  _registerAuth(auth);
  final paths = _mockRotation([401]);
  await _finishSplash(tester, leavesSplash: false);
  expect(paths, [StringValue.apiRefreshPath]);
  expect(find.byType(DashboardPage), findsNothing);
  await _confirmSessionExpiry(tester);
}

Future<void> _testRefreshResume(WidgetTester tester) async {
  await _openDashboard(tester, 'ADMIN');
  final auth = Get.find<AuthService>() as _TestAuthService;
  auth.saved = _expiredSession();
  final paths = _mockRotation([503, 200]);
  final guard = Get.find<SessionGuard>();
  expect(guard.canUseAccessToken(_expiredAccessToken), isFalse);
  guard.didChangeAppLifecycleState(AppLifecycleState.resumed);
  guard.didChangeAppLifecycleState(AppLifecycleState.resumed);
  await tester.pumpAndSettle();
  expect(paths, [StringValue.apiRefreshPath]);
  expect(auth.accessToken, _expiredAccessToken);
  await tester.tap(find.text(StringValue.dashboardRetry));
  await tester.pumpAndSettle();
  expect(paths, [StringValue.apiRefreshPath, StringValue.apiRefreshPath]);
  expect(auth.accessToken, _testAccessToken);
  expect(auth.saved?.refreshToken, 'rotated');
  expect(find.byType(BaseDialog), findsNothing);
  guard.didChangeAppLifecycleState(AppLifecycleState.paused);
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
      Get.find<SessionGuard>().canUseAccessToken(
        Get.find<AuthService>().accessToken!,
      ),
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

Future<void> _testManagerHomeScroll(WidgetTester tester) async {
  final adapter = await _openDashboard(
    tester,
    'MANAGER',
    responses: const [(200, 'null'), (200, 'null')],
  );
  tester.view.physicalSize = const Size(300, 440);
  await tester.pumpAndSettle();

  final scrollView = find.byType(SingleChildScrollView);
  final scrollable = find.descendant(
    of: scrollView,
    matching: find.byType(Scrollable),
  );
  final position = tester.state<ScrollableState>(scrollable).position;
  expect(position.maxScrollExtent, greaterThan(0));
  await tester.drag(scrollView, const Offset(0, -1200));
  await tester.pumpAndSettle();
  final lastShortcut = find.text(ManagerHomeStrings.opMovements);
  expect(lastShortcut.hitTestable(), findsOneWidget);
  final shortcutPosition = tester.getTopLeft(lastShortcut);
  await tester.drag(scrollView, const Offset(0, -160));
  await tester.pump();
  expect(find.byType(StretchingOverscrollIndicator), findsNothing);
  expect(position.pixels, position.maxScrollExtent);
  expect(tester.getTopLeft(lastShortcut), shortcutPosition);

  position.jumpTo(position.minScrollExtent);
  await tester.pumpAndSettle();
  expect(adapter.shiftCalls, 1);
  await tester.drag(scrollView, const Offset(0, 300));
  await tester.pumpAndSettle();
  expect(adapter.shiftCalls, 2);
  expect(tester.takeException(), isNull);
}

Future<void> _testManagerBottomInset(WidgetTester tester) async {
  await _openDashboard(tester, 'MANAGER');
  tester.view.physicalSize = const Size(390, 540);
  addTearDown(tester.view.resetPadding);
  final background = find.byWidgetPredicate(
    (widget) =>
        widget is Image &&
        widget.image == const AssetImage(StringIcon.managerBgTet),
  );
  final navigation = find.byType(BaseBottomNavigation);
  final tab = find.text(ManagerHomeStrings.navInventory);

  for (final bottomInset in [24.0, 48.0]) {
    tester.view.padding = FakeViewPadding(bottom: bottomInset);
    await tester.pumpAndSettle();
    expect(tester.getRect(background).bottom, 540);
    expect(tester.getRect(navigation).bottom, 540);
    expect(tester.getRect(tab).bottom, lessThan(540 - bottomInset));
    final scroll = find.byType(SingleChildScrollView);
    await tester.drag(scroll, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(
      find.text(ManagerHomeStrings.opMovements).hitTestable(),
      findsOneWidget,
    );
  }
  await tester.tap(tab);
  await tester.pumpAndSettle();
  expect(Get.currentRoute, AppPages.dashboard);
  expect(find.text(StockStrings.batches).hitTestable(), findsOneWidget);
  expect(tester.takeException(), isNull);
}

Future<void> _testManagerHomeSkeleton(
  WidgetTester tester, {
  required int statusCode,
}) async {
  final failed = statusCode != 200;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: failed);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final adapter = await _openDashboard(
    tester,
    'MANAGER',
    responses: const [(200, 'null'), (200, 'null')],
  );
  tester.view.physicalSize = const Size(390, 850);
  await tester.pumpAndSettle();
  final skeleton = find.byType(BaseSkeleton);
  expect(skeleton, findsNothing);

  final response = Completer<ResponseBody>();
  adapter.lowStockResponse = response.future;
  final operation = find.text(ManagerHomeStrings.opImport);
  final operationPosition = tester.getTopLeft(operation);
  await _pullToRefreshManagerHome(tester);
  expect(skeleton, findsNWidgets(3));
  final shimmer = find.descendant(
    of: skeleton,
    matching: find.byType(ShaderMask),
  );
  expect(shimmer, findsNWidgets(failed ? 0 : 3));
  expect(operation.hitTestable(), findsOneWidget);
  expect(tester.getTopLeft(operation), operationPosition);
  expect(find.byType(RefreshProgressIndicator), findsOneWidget);
  await tester.pump(const Duration(milliseconds: 1300));
  expect(skeleton, findsNWidgets(3));
  response.complete(adapter._jsonResponse(statusCode, _refreshedLowStock));
  await _expectManagerRefreshFinished(tester, failed: failed);
}

Future<void> _testFastManagerRefresh(WidgetTester tester) async {
  await _openDashboard(
    tester,
    'MANAGER',
    responses: const [(200, 'null'), (200, 'null')],
  );
  final skeleton = find.byType(BaseSkeleton);
  final refreshIndicator = find.byType(RefreshProgressIndicator);
  await _pullToRefreshManagerHome(tester);
  expect(refreshIndicator, findsOneWidget);
  expect(skeleton, findsNWidgets(3));
  for (final block in tester.widgetList<BaseSkeleton>(skeleton)) {
    expect(block.color, BaseColor.skeletonBase);
    expect(block.highlight, BaseColor.skeletonHighlight);
  }
  await tester.pump(const Duration(milliseconds: 1199));
  expect(skeleton, findsNWidgets(3));
  await tester.pump(const Duration(milliseconds: 1));
  await tester.pump();
  expect(skeleton, findsNothing);
  await tester.pumpAndSettle();
  expect(refreshIndicator, findsNothing);
  expect(tester.takeException(), isNull);
}

Future<void> _pullToRefreshManagerHome(WidgetTester tester) async {
  await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 300));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump();
}

Future<void> _expectManagerRefreshFinished(
  WidgetTester tester, {
  required bool failed,
}) async {
  await tester.pumpAndSettle();
  expect(find.byType(BaseSkeleton), findsNothing);
  expect(find.text(ManagerHomeStrings.todayRevenue), findsOneWidget);
  final updated = find.text(
    ManagerHomeStrings.lowStockSubtitle('Water', 8, 'chai'),
  );
  expect(updated, failed ? findsNothing : findsOneWidget);
  expect(tester.takeException(), isNull);
}

const _refreshedLowStock =
    '[{"name":"Water","sku":"NUOC500","base_unit":"chai",'
    '"available_base_qty":8,"min_stock_threshold":10}]';

Future<void> _submitPasswordChange(
  WidgetTester tester, {
  bool fail = false,
}) async {
  final api = await _openPasswordDialog(tester);
  api.failPasswordChange = fail;
  final fields = find.byType(TextField);
  await tester.enterText(fields.first, 'a' * 8);
  await tester.enterText(fields.last, 'b' * 8);
  await _tapPasswordAction(tester, CashierStrings.updatePassword);
  await _agree(tester);
}

void _expectCashierDialog(WidgetTester tester, String title) {
  expect(find.widgetWithText(BaseDialog, title), findsOneWidget);
  final dialog = tester.widget<Dialog>(find.byType(Dialog));
  expect(dialog.elevation, 0);
  expect(
    (dialog.shape as RoundedRectangleBorder).side.color,
    BaseColor.tetGoldBorder,
  );
}

Future<_LoginAdapter> _openPasswordDialog(WidgetTester tester) async {
  final api = await _openDashboard(tester, 'CASHIER');
  tester.view.physicalSize = const Size(390, 844);
  await tester.pumpAndSettle();
  await tester.tap(find.text(SalesStrings.profile));
  await tester.pumpAndSettle();
  await _tapPasswordAction(tester, StringValue.changePassword);
  expect(find.text(CashierStrings.passwordTitle), findsOneWidget);
  _expectCashierDialog(tester, CashierStrings.passwordTitle);
  final dialog = tester.widget<Dialog>(find.byType(Dialog));
  expect(tester.getSize(find.byWidget(dialog.child!)).width, 358);
  expect(tester.getSize(find.byType(TextField).first).width, 318);
  return api;
}

Future<void> _tapPasswordAction(WidgetTester tester, String label) async {
  final action = find.text(label);
  await tester.ensureVisible(action);
  await tester.pumpAndSettle();
  await tester.tap(action);
  await tester.pumpAndSettle();
}

void _expectSelectedChip(String label) {
  final selected = find.byWidgetPredicate(
    (widget) =>
        widget is Semantics &&
        widget.properties.inMutuallyExclusiveGroup == true &&
        widget.properties.selected == true,
  );
  expect(selected, findsOneWidget);
  expect(
    find.descendant(of: selected, matching: find.text(label)),
    findsOneWidget,
  );
}

Future<void> _tapInvoiceChip(WidgetTester tester, String label) async {
  final chip = find.text(label).first;
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Future<_LoginAdapter> _openDashboard(
  WidgetTester tester,
  String? role, {
  List<(int, String)> responses = const [(200, 'null')],
  (int, String)? profileResponse,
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
  final adapter = _LoginAdapter(
    shiftResponses: responses,
    profileResponse: profileResponse,
  );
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
  expect(find.text(StringValue.loginBrand), findsOneWidget);
  expect(find.text(StringValue.loginAccountHelp), findsOneWidget);
  expect(find.byType(BaseAppBar), findsNothing);
  expect(find.byTooltip(StringValue.accountMenu), findsNothing);
  await _checkKeyboardLayout(tester);
  await tester.tap(find.widgetWithText(FilledButton, StringValue.loginButton));
  await tester.pump();
  expect(find.text(StringValue.loginUsernameRequired), findsOneWidget);
  expect(find.text(StringValue.loginPasswordRequired), findsOneWidget);

  expect(adapter.calls, 0);
  await _submitLogin(tester, auth, adapter);
}

Future<void> _checkKeyboardLayout(WidgetTester tester) async {
  tester.view.viewInsets = const FakeViewPadding(bottom: 260);
  addTearDown(tester.view.resetViewInsets);
  await tester.pump();
  final submit = find.widgetWithText(FilledButton, StringValue.loginButton);
  await tester.ensureVisible(submit);
  await tester.pump();
  expect(submit.hitTestable(), findsOneWidget);
  expect(tester.takeException(), isNull);
  tester.view.resetViewInsets();
  await tester.pump();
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
  expect(auth.saved?.refreshToken, 'test-refresh');
  expect(find.byType(DashboardPage), findsOneWidget);
  expect(find.byType(LoginPage), findsNothing);
  expect(find.text(ManagerHomeStrings.opImport), findsOneWidget);
  expect(find.text(ManagerHomeStrings.todayRevenue), findsOneWidget);
  expect(adapter.shiftCalls, 1);
  expect(tester.takeException(), isNull);
}

Future<void> _testLiquidFill(WidgetTester tester) async {
  _registerAuth(_TestAuthService());
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(const MyApp());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 850));
  final splash = Get.find<SplashController>();
  final glass = tester.widget<BaseLiquidGlass>(find.byType(BaseLiquidGlass));
  expect(glass.shine.value, 0);
  expect(splash.logoFill.value, closeTo(0.5, 0.01));
  expect(splash.screenFill.value, 0);
  await tester.pump(const Duration(milliseconds: 825));
  expect(glass.shine.value, closeTo(0.5, 0.01));
  expect(splash.logoOpacity.value, 1);
  await tester.pump(const Duration(milliseconds: 525));
  expect(glass.shine.value, 1);
  expect(splash.screenFill.value, closeTo(0.5, 0.01));
  await _checkSplashSizes(tester);
  await tester.pumpAndSettle();
}

Future<void> _checkSplashSizes(WidgetTester tester) async {
  for (final size in _screenSizes) {
    for (final scale in _textScales) {
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pump();
      expect(tester.getSize(_waves.last), size);
      _expectSplashBackground(tester);
      final clip = tester.widget<ClipPath>(_waves.last).clipper!.getClip(size);
      expect(clip.contains(size.center(Offset.zero).translate(0, 60)), isTrue);
      expect(
        clip.contains(size.center(Offset.zero).translate(0, -60)),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    }
  }
}

Future<void> _testWaterWaitsForData(WidgetTester tester) async {
  final response = Completer<ResponseBody>();
  final wave = await _openSplashToManager(tester, response.future);
  await tester.pump(const Duration(seconds: 2));
  expect(wave.level.value, 1);

  response.complete(_LoginAdapter()._jsonResponse(200, '[]'));
  await _finishTransition(tester);
  await _finishTransition(tester);
  await _finishTransition(tester);
  expect(_waves, findsNothing);
}

Future<void> _testWaterStopsWaiting(WidgetTester tester) async {
  final response = Completer<ResponseBody>();
  final wave = await _openSplashToManager(tester, response.future);
  await tester.pump(const Duration(milliseconds: 2500));
  expect(wave.level.value, 1);

  for (var i = 0; i < 4; i++) {
    await _finishTransition(tester);
  }
  expect(_waves, findsNothing);
  expect(find.byType(DashboardPage), findsOneWidget);
}

/// Starts a signed-in manager and stops once the water covers the dashboard.
Future<BaseLiquidFill> _openSplashToManager(
  WidgetTester tester,
  Future<ResponseBody> lowStock,
) async {
  _registerAuth(
    _TestAuthService()
      ..saved = LoginResponse(
        accessToken: _testAccessToken,
        user: User(id: 1, role: 'MANAGER'),
      )
      ..isLoggedIn = true,
  );
  final dio = BaseApi().dio;
  final original = dio.httpClientAdapter;
  dio.httpClientAdapter = _LoginAdapter()..lowStockResponse = lowStock;
  addTearDown(() => dio.httpClientAdapter = original);
  await tester.pumpWidget(const MyApp());
  await tester.pump();
  await tester.pump(SplashController.progressDuration);
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 16));
  final wave = tester.widget<ClipPath>(_waves.last).clipper! as BaseLiquidFill;
  expect(wave.draining, isTrue);
  return wave;
}

Finder get _waves => find.byWidgetPredicate(
  (widget) => widget is ClipPath && widget.clipper is BaseLiquidFill,
);

void _expectSplashBackground(WidgetTester tester) {
  final wave = _waves.last;
  final image = find.descendant(of: wave, matching: find.byType(SvgPicture));
  final background = tester.widget<SvgPicture>(image);
  expect(background.bytesLoader, const SvgAssetLoader(StringIcon.splashTet));
  expect(background.fit, BoxFit.cover);
  expect(tester.getRect(image), tester.getRect(wave));
}

Future<void> _finishSplash(
  WidgetTester tester, {
  bool leavesSplash = true,
}) async {
  await tester.pumpWidget(const MyApp());
  final splash = Get.find<SplashController>();
  expect(_waves, findsNWidgets(2));
  expect(splash.logoFill.value, 0);
  final halfDuration = SplashController.progressDuration ~/ 2;
  await tester.pump();
  await tester.pump(halfDuration);
  expect(splash.logoFill.value, 1);
  expect(splash.screenFill.value, 0);
  expect(find.byType(LoginPage), findsNothing);

  await tester.pump(halfDuration);
  await tester.pump(const Duration(milliseconds: 16));
  if (leavesSplash) await _checkSplashDrain(tester);
  await _finishTransition(tester);
  expect(_waves, leavesSplash ? findsNothing : findsNWidgets(2));
}

Future<void> _checkSplashDrain(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 150));
  final wave = tester.widget<ClipPath>(_waves.last).clipper! as BaseLiquidFill;
  expect(wave.draining, isTrue);
  _expectSplashBackground(tester);
  await tester.pump(const Duration(milliseconds: 300));
  // One frame paints the loaded data, the next one starts the drain.
  await tester.pump();
  await tester.pump();
  expect(wave.level.value, closeTo(1, 0.001));
  for (var ms = 20; ms <= 1200; ms += 20) {
    final before = wave.level.value;
    await tester.pump(const Duration(milliseconds: 20));
    // Ease in and out: barely moves at both ends, never jumps in between.
    final isEdge = ms == 20 || ms == 1200;
    expect(
      before - wave.level.value,
      inInclusiveRange(0, isEdge ? 0.004 : 0.032),
      reason: 'Drain step at ${ms}ms',
    );
    if (ms != 600) continue;
    expect(tester.widget<ClipPath>(_waves.last).clipper, same(wave));
    expect(wave.level.value, closeTo(0.5, 0.01));
    _expectSplashBackground(tester);
    final size = tester.getSize(_waves.last);
    final water = wave.getClip(size);
    expect(water.contains(Offset(size.width / 2, size.height * 0.25)), isFalse);
    expect(water.contains(Offset(size.width / 2, size.height * 0.75)), isTrue);
  }
  expect(wave.level.value, 0);
}

class _TestAuthService extends AuthService {
  @override
  Future<void> storeRotation(LoginResponse session) => saveSession(session);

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
  _LoginAdapter({
    this.shiftResponses = const [(200, 'null')],
    this.profileResponse,
  });

  (int, String)? profileResponse;
  bool offline = false;
  Future<void>? ordersReady;
  int profileCalls = 0;
  int batchCalls = 0;

  final List<(int, String)> shiftResponses;
  final employeeRequests = <Object?>[];
  final reports = <Map<String, String>>[];
  bool failReport = false;

  /// Sales dated today and yesterday instead of the fixed December days.
  bool recentSales = false;
  bool failPasswordChange = false;
  final productWrites = <RequestOptions>[];
  int? availableStock;
  int inactiveRequests = 0;
  int activeProductRequests = 0;
  bool failRestore = false;
  bool restored = false;
  int calls = 0;
  int shiftCalls = 0;
  int stock = 5;
  bool includeImportPack = false;
  Future<ResponseBody>? lowStockResponse;
  Future<ResponseBody>? shiftListResponse;
  final shiftListRequests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final productResponse = _productResponse(options);
    if (options.uri.path == StringValue.apiCreateUserPath &&
        options.method == 'GET') {
      return _jsonResponse(
        200,
        '{"rows":[{"id":2,"role":"CASHIER","username":"staff01","isActive":true}],"hasMore":false}',
      );
    }
    const role = '{"id":4,"name":"STOCK","description":"Kho","userCount":0}';
    if (options.uri.path == StringValue.apiRoles) {
      return _jsonResponse(200, '[$role]');
    }
    if (options.uri.path == '${StringValue.apiRoles}/4') {
      return _jsonResponse(200, role);
    }
    if (options.uri.path == '${StringValue.apiVietQr}/42/status') {
      return _jsonResponse(
        200,
        '{"orderId":"42","status":"PENDING_PAYMENT","bankAmount":10000,"paymentCode":"PAY42","isExpired":false}',
      );
    }
    if (options.uri.path == '/api/reports/inventory-valuation') {
      return _jsonResponse(200, '{"grandTotalValue":"15000.50"}');
    }
    if (options.uri.path == '/api/reports/top-products') {
      return _jsonResponse(
        200,
        '{"rows":[{"name":"Milk","revenue":"1200.00","totalBaseQty":3}]}',
      );
    }
    if (options.uri.path == StringValue.apiChangePassword) {
      expectSync(options.method, 'POST');
      if (failPasswordChange) return _jsonResponse(400, '{}');
      return _jsonResponse(200, '{}');
    }
    if (options.uri.path == StringValue.apiMe) {
      profileCalls++;
      if (profileResponse case (final status, final body)) {
        return _jsonResponse(status, body);
      }
      return _jsonResponse(
        200,
        '{"id":1,"role":"ADMIN","username":"admin01","fullName":null}',
      );
    }
    if (options.uri.path == '/api/inventory/low-stock') {
      if (lowStockResponse case final response?) return response;
      return _jsonResponse(
        200,
        '[{"name":"Water","sku":"NUOC500","base_unit":"chai","available_base_qty":6,"min_stock_threshold":10}]',
      );
    }
    if (options.uri.path == '/api/inventory/movements') {
      return _jsonResponse(
        200,
        '{"rows":[{"productName":"Water","batchCode":"LO-01","type":"SALE","beforeQty":12,"qtyChange":-2,"afterQty":10,"createdAt":"2026-12-21T03:30:00Z","createdByUsername":"long_cashier_username_0123456789","note":"Ghi chú kiểm tra xuống dòng trên màn hình điện thoại nhỏ."}],"hasMore":false}',
      );
    }
    if (options.uri.path == '/api/inventory/batches') {
      if (!options.queryParameters.containsKey('expiringInDays')) batchCalls++;
      const alternate =
          '{"id":2,"productId":1,"batchCode":"LO-002","productName":"Water","remainingQty":12,"baseUnit":"chai"}';
      final additional = options.uri.queryParameters['productId'] == '1'
          ? ',$alternate'
          : '';
      return _jsonResponse(
        200,
        '{"rows":[{"id":1,"productId":1,"batchCode":"LO-001","productName":"Water","remainingQty":$stock,"baseUnit":"chai"}$additional],"hasMore":false}',
      );
    }
    if (options.uri.path == '/api/inventory/adjust') {
      expect(options.data, {
        'batchId': 1,
        'type': 'STOCKTAKE_ADJUST',
        'qtyChange': -2,
        'note': 'Kiểm kê kho',
      });
      final before = stock;
      stock -= 2;
      return _jsonResponse(
        200,
        '{"batchId":1,"beforeQty":$before,"afterQty":$stock}',
      );
    }
    if (options.uri.path.startsWith(StringValue.apiOrdersPath)) {
      if (ordersReady != null) await ordersReady;
      return _invoices(options);
    }
    if (options.uri.path == StringValue.apiSalesReportPath) {
      expect(options.method, 'GET');
      expect(options.headers['Authorization'], 'Bearer $_testAccessToken');
      reports.add(options.uri.queryParameters);
      if (failReport) return _jsonResponse(500, '{}');
      if (options.uri.queryParameters['groupBy'] == 'shift') {
        return _jsonResponse(200, '{"groupBy":"shift","rows":[]}');
      }
      final today = recentSales ? vietnamToday() : DateTime(2026, 12, 9);
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      String iso(DateTime date) => date.toIso8601String().substring(0, 10);
      return _jsonResponse(200, '''{"groupBy":"day","rows":[
        {"bucket":"${iso(today)}","orderCount":2,"revenue":"30000.00","cogs":"20000","grossProfit":"10000","ordersWithoutCost":0},
        {"bucket":"${iso(yesterday)}","orderCount":1,"revenue":"25000","cogs":null,"grossProfit":null,"ordersWithoutCost":1}
      ]}''');
    }
    if (options.uri.path == StringValue.apiShiftHistoryPath ||
        options.uri.path == StringValue.apiPendingShiftsPath) {
      shiftListRequests.add(options);
      return shiftListResponse ??
          _jsonResponse(
            200,
            options.uri.path == StringValue.apiPendingShiftsPath
                ? '[]'
                : _emptyShiftPage,
          );
    }
    if (productResponse != null) return productResponse;
    if (options.uri.path == StringValue.apiCurrentShiftPath) {
      if (offline) {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'Offline',
        );
      }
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

  final orderQueries = <Map<String, String>>[];

  ResponseBody _invoices(RequestOptions options) {
    expectSync(options.method, 'GET');
    expectSync(options.headers['Authorization'], 'Bearer $_testAccessToken');
    final status = options.uri.queryParameters['status'] ?? 'COMPLETED';
    final summary =
        '"orderId":"42","orderCode":"ORD42","createdAt":"2026-12-19T03:00:00Z",'
        '"cashierId":1,"shiftId":7,"status":"$status","subtotal":"20000.00","discountTotal":"0.00","total":"20000.00"';
    if (options.uri.path == StringValue.apiOrdersPath) {
      orderQueries.add(options.uri.queryParameters);
      return _jsonResponse(
        200,
        '{"rows":[{$summary}],"page":1,"pageSize":20,"hasMore":false}',
      );
    }
    expectSync(options.uri.path, '/api/orders/42');
    return _jsonResponse(
      200,
      '{$summary,"items":[{"productName":"Nước suối","unitName":"chai","qty":2,"unitPrice":"10000.00","lineTotal":"20000.00"}],"payments":[{"method":"CASH","amount":"20000.00"}]}',
    );
  }

  ResponseBody? _productResponse(RequestOptions options) {
    final path = options.uri.path;
    if (path == StringValue.apiProductsPath && options.method == 'GET') {
      return _listProducts(options);
    }
    if (path == '${StringValue.apiProductsPath}/7') {
      return _restoreProduct(options);
    }
    if (path == StringValue.apiProductsPath && options.method == 'POST') {
      productWrites.add(options);
      if (options.data case {'units': [{'barcode': '0123456'}]}) {
        return _jsonResponse(409, '{"message":"Mã vạch đã tồn tại"}');
      }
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
      if (options.data case {'batchCode': 'LO-001'} when includeImportPack) {
        return _jsonResponse(
          409,
          '{"message":"Mã lô đã tồn tại cho sản phẩm này."}',
        );
      }
      stock += (options.data as Map)['qty'] as int;
      return _jsonResponse(201, '{"batchId":5}');
    }
    return null;
  }

  ResponseBody _restoreProduct(RequestOptions options) {
    expect(options.method, 'PATCH');
    productWrites.add(options);
    if (failRestore) return _jsonResponse(500, '{}');
    restored = true;
    return _jsonResponse(
      200,
      '{"id":7,"name":"Nước cam","sku":"CAM01","base_unit":"chai","is_active":true}',
    );
  }

  ResponseBody _listProducts(RequestOptions options) {
    ResponseBody page(String rows) => _jsonResponse(
      200,
      '{"rows":$rows,"page":1,"pageSize":20,"hasMore":false}',
    );
    if (options.uri.queryParameters['is_active'] == 'false') {
      inactiveRequests++;
      return page(restored ? '[]' : '[$_inactiveJson]');
    }
    activeProductRequests++;
    if (options.uri.queryParameters['search'] == 'missing') return page('[]');
    if (restored) {
      return page('[${_testProductJson(stock)},$_inactiveJson]');
    }
    final product = _testProductJson(stock);
    if (includeImportPack) {
      final packed = product.replaceFirst(
        '$_testUnitJson]',
        '$_testUnitJson,'
            '{"id":4,"unit_name":"Lốc 6","conversion_rate":6,"barcode":null,"price":"60000.00"}]',
      );
      return page('[$packed]');
    }
    return page('[$product]');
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
const _inactiveJson =
    '{"id":7,"name":"Nước cam","sku":"CAM01","base_unit":"chai",'
    '"units":[{"id":9,"unit_name":"chai","conversion_rate":1,'
    '"barcode":"0123456","price":"12000"}]}';
String _testProductJson(int? stock) =>
    '{"id":1,"name":"Nước suối 500 ml","sku":"NUOC500","available_base_qty":$stock,'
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
  for (var frame = 0; frame < 12; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _agree(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.text(ConfirmStrings.agree));
  await tester.pumpAndSettle();
}
