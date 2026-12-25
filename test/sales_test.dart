import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/dialog/base_dialog.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/features/sales/view/checkout_page.dart';
import 'package:mini_mart_flutter/features/sales/view/sale_lookup_page.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';
import 'package:mini_mart_flutter/features/login/model/login_response.dart';
import 'package:mini_mart_flutter/features/product/repository/product_repository.dart';
import 'package:mini_mart_flutter/features/sales/controller/sales_controller.dart';
import 'package:mini_mart_flutter/features/sales/model/sale.dart';
import 'package:mini_mart_flutter/features/sales/repository/sales_repository.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_page.dart';
import 'package:mini_mart_flutter/features/shift/repository/shift_repository.dart';

void main() {
  setUp(() async {
    final directory = await Directory.systemTemp.createTemp('mini_mart_sales_');
    Hive.init(directory.path);
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });
  });

  _entryTests();
  testWidgets('Cart summary keeps checkout aligned at all sizes', _cartLayout);
  _discountTest();
  _zeroTest();
  _pendingTests();
  testWidgets(
    'VietQR shows one success dialog for completed order 25',
    _qrSuccess,
  );
  test('VietQR rechecks status after rejected cancellation', _qrRejectedCancel);
  testWidgets('VietQR polling confirms payment without a tap', _qrPolling);
  test(
    'VietQR keeps the cart when cancellation is confirmed by status',
    () async {
      final api = _SalesApi()..qrOrderId = '25';
      final sales = await _waitingQr(api);
      api.qrStatus = 'CANCELLED';
      expect(await sales.checkQr(cancel: true), isNull);
      expect(sales.checkoutError.value, SalesStrings.qrCancelled);
      expect(sales.pending.value, isNull);
      expect(sales.cart, isNotEmpty);
    },
  );
  _priceTests();
  _checkoutTests();
  testWidgets(
    'Cashier validates split cash inline before submitting',
    _splitValidation,
  );
  testWidgets(
    'Cashier checkout waits on the form and sends once',
    _waitingCheckout,
  );
  testWidgets(
    'Cashier checkout explains API rejection and keeps items',
    _rejectedCheckout,
  );
  _bankTests();
}

Future<void> _cartLayout(WidgetTester tester) async {
  final api = _SalesApi();
  await tester.runAsync(() => api.repository.pending(1));
  final sales = Get.put(api.controller());
  addTearDown(() => Get.reset());
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(const MaterialApp(home: SalesPage()));
  await tester.pumpAndSettle();
  await tester.runAsync(() => _addScannedUnits(sales));
  for (final size in _salesSizes) {
    tester.view.physicalSize = size;
    for (final scale in [1.0, 1.3]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpAndSettle();
      _expectCartLayout(tester, scale);
      expect(tester.takeException(), isNull);
    }
  }
  await tester.tap(find.text(SalesStrings.checkout));
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.checkTitle), findsOneWidget);
}

void _expectCartLayout(WidgetTester tester, double scale) {
  final label = find.text(SalesStrings.checkout);
  final button = find.widgetWithText(BaseButton, SalesStrings.checkout);
  final face = find.descendant(of: button, matching: find.byType(Ink));
  final bar = tester.getRect(face);
  final ink = tester.widget<Ink>(face);
  expect(
    ink.padding!.add(ink.decoration!.padding).resolve(TextDirection.ltr),
    const EdgeInsets.fromLTRB(16, 12, 14, 12),
  );
  final badge = tester.getRect(
    find.ancestor(of: label, matching: find.byType(Container)).first,
  );
  final total = tester.getRect(
    find.descendant(of: button, matching: find.byType(Column)),
  );
  expect(total.left - bar.left, closeTo(16, 0.5));
  expect(total.top - bar.top, greaterThanOrEqualTo(12));
  expect(total.center.dy, closeTo(bar.center.dy, 0.5));
  expect(bar.right - badge.right, closeTo(14, 0.5));
  final text = tester.getRect(
    find.ancestor(of: label, matching: find.byType(FittedBox)).first,
  );
  expect(text.left - badge.left, closeTo(12, 0.5));
  expect(badge.right - text.right, closeTo(4 + 13 + 10, 0.5));
  expect(badge.center.dy, closeTo(bar.center.dy, 0.5));
  if (scale == 1) expect(bar.height, closeTo(60, 0.5));
}

void _entryTests() {
  testWidgets(
    'Scanner centers its guide and keeps actions at the bottom',
    _scannerLayout,
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
  test(
    'A cashier needs an open shift before loading products or selling',
    () async {
      final api = _SalesApi(openShift: false);
      final sales = api.controller();
      await sales.load();

      expect(sales.shiftId.value, isNull);
      expect(api.paths, [StringValue.apiCurrentShiftPath]);
      expect(await sales.submit(SalePayment.cash), isNull);
      expect(api.attempts, isEmpty);
    },
  );

  testWidgets(
    'Barcode lookup shows a missing code and adds the matched unit',
    _testLookup,
  );
  testWidgets(
    'Scanning previews the matched unit before adding it',
    _testScanToCart,
  );

  test(
    'Split checkout preserves its UUID and payload after a lost response and restart',
    _testRetry,
  );
}

void _discountTest() {
  test('Discount is validated and persisted with split payment', () async {
    final api = _SalesApi();
    final sales = api.controller(manager: true);
    await sales.load();
    await _addScannedUnits(sales);
    await sales.submit(SalePayment.cash, discount: '20001');
    await sales.submit(SalePayment.cash, discount: '1000');
    expect(api.attempts, isEmpty);
    await sales.submit(
      SalePayment.split,
      cash: 700000,
      discount: '2.000',
      reason: '  Promo  ',
    );
    final saved = SaleAttempt.decode(sales.pending.value!.encode());
    expect(saved.payload['discountReason'], 'Promo');
    expect(saved.discount, 200000);
    expect(saved.total, 1800000);
    expect(saved.payments.last.$2, 1100000);
  });
}

void _zeroTest() {
  test(
    'Cashiers cannot discount, managers need a reason and zero due has no payment',
    () async {
      final api = _SalesApi();
      for (final manager in [false, true]) {
        final sales = api.controller(manager: manager);
        await sales.load();
        await _addScannedUnits(sales);
        await sales.submit(SalePayment.cash, discount: '20000');
        expect(
          sales.checkoutError.value,
          manager ? SalesStrings.reasonError : SalesStrings.managerOnly,
        );
        expect(api.attempts, isEmpty);
        if (manager) {
          await sales.submit(
            SalePayment.cash,
            discount: '20000',
            reason: 'Promo',
          );
        }
      }
      expect(api.attempts.single.data['payments'], isEmpty);
    },
  );
}

Future<SalesController> _waitingQr(_SalesApi api) async {
  final sales = api.controller();
  await sales.load();
  await _addScannedUnits(sales);
  await sales.submit(SalePayment.vietQr);
  await sales.submit(SalePayment.vietQr);
  expect(sales.pending.value?.qr?.data.id, api.qrOrderId);
  return sales;
}

Future<void> _qrSuccess(WidgetTester tester) async {
  final api = _SalesApi()..qrOrderId = '25';
  final sales = (await tester.runAsync(() => _waitingQr(api)))!;
  await tester.pumpWidget(MaterialApp(home: CheckoutPage(sales: sales)));
  await tester.pumpAndSettle();
  api.qrStatus = 'COMPLETED';
  final reload = find.text(SalesStrings.qrReload);
  await tester.ensureVisible(reload);
  await tester.runAsync(() async {
    final cleared = sales.pending.stream.firstWhere((value) => value == null);
    await tester.tap(reload);
    await cleared.timeout(const Duration(seconds: 3));
  });
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 4));
  expect(find.text(SalesStrings.success, skipOffstage: false), findsOneWidget);
  expect(sales.cart, isEmpty);
  expect(api.paths.where((p) => p.endsWith('/25/status')), hasLength(2));
}

Future<void> _qrPolling(WidgetTester tester) async {
  final api = _PollingApi()..qrOrderId = '25';
  final sales = (await tester.runAsync(() => _waitingQr(api)))!;
  await tester.pumpWidget(MaterialApp(home: CheckoutPage(sales: sales)));
  await tester.pumpAndSettle();
  api.qrStatus = 'COMPLETED';
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.success, skipOffstage: false), findsOneWidget);
  expect(api.paths.where((p) => p.endsWith('/25/status')), hasLength(2));
}

Future<void> _qrRejectedCancel() async {
  final api = _SalesApi()..qrOrderId = '25';
  final sales = await _waitingQr(api);
  expect(await sales.checkQr(cancel: true), isNull);
  expect(api.paths.last, endsWith('/25/status'));
  expect(sales.checkoutError.value, 'Cannot cancel');
  expect(sales.cart, isNotEmpty);
  api.qrStatus = 'COMPLETED';
  expect((await sales.checkQr(cancel: true))?.id, '25');
  expect(sales.pending.value, isNull);
  expect(sales.cart, isEmpty);
  expect(sales.checkoutError.value, isNull);
}

void _pendingTests() {
  test('VietQR accepts PAID only for the pending order', () async {
    final api = _SalesApi();
    final sales = api.controller();
    await sales.load();
    await _addScannedUnits(sales);
    await sales.submit(SalePayment.vietQr);
    await sales.submit(SalePayment.vietQr);

    api.qrStatus = 'PAID';
    api.qrOrderId = '8';
    expect(await sales.checkQr(), isNull);
    expect(sales.pending.value?.qr?.data.id, '7');
    expect(sales.cart, isNotEmpty);

    api.qrOrderId = '7';
    expect((await sales.checkQr())?.id, '7');
    expect(sales.pending.value, isNull);
    expect(sales.cart, isEmpty);
    expect(await api.repository.pending(1), isNull);
  });
  testWidgets('Cashier keeps payment after dismissing VietQR cancellation', (
    tester,
  ) async {
    final api = _SalesApi();
    final sales = api.controller();
    await tester.runAsync(() async {
      await sales.load();
      await _addScannedUnits(sales);
      await sales.submit(SalePayment.vietQr);
      await sales.submit(SalePayment.vietQr);
    });
    expect(sales.pending.value?.qr, isNotNull);
    await tester.pumpWidget(MaterialApp(home: CheckoutPage(sales: sales)));
    await tester.pumpAndSettle();
    expect(find.text(sales.pending.value!.qr!.data.code), findsNothing);
    final cancel = find.text(SalesStrings.cancel);
    await tester.ensureVisible(cancel);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(BaseDialog, SalesStrings.qrCancelAsk),
      findsOneWidget,
    );
    await tester.tap(find.text(SalesStrings.qrKeep));
    await tester.pumpAndSettle();
    expect(find.byType(BaseDialog), findsNothing);
    expect(sales.pending.value?.qr, isNotNull);
    expect(api.paths.any((path) => path.endsWith('/cancel')), isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  test(
    'Cancelling pending QR releases the saved attempt and keeps the cart',
    () async {
      final api = _SalesApi();
      final sales = api.controller();
      await sales.load();
      await _addScannedUnits(sales);
      await sales.submit(SalePayment.vietQr);
      await sales.submit(SalePayment.vietQr);
      expect(sales.pending.value?.qr, isNotNull);
      expect(await sales.checkQr(cancel: true), isNull);
      expect(sales.pending.value, isNull);
      expect(sales.cart, isNotEmpty);
      expect(await api.repository.pending(1), isNull);
    },
  );
  test(
    'A rejected discount releases the pending key and retains the cart',
    () async {
      final api = _SalesApi()..forbidden = true;
      final sales = api.controller(manager: true);
      await sales.load();
      await _addScannedUnits(sales);
      await sales.submit(SalePayment.cash, discount: '1000', reason: 'Promo');
      expect(sales.checkoutError.value, 'Forbidden');
      expect(await api.repository.pending(1), isNull);
      expect(sales.pending.value, isNull);
      expect(sales.count, 2);
      api.forbidden = false;
      expect(await sales.submit(SalePayment.cash), isNotNull);
    },
  );
}

void _priceTests() {
  test('A price change needs confirmation before submitting', () async {
    final api = _SalesApi();
    final sales = api.controller();
    await sales.load();
    await _addScannedUnits(sales);
    api.price = '12000.00';
    await sales.submit(SalePayment.cash);
    expect(sales.checkoutError.value, SalesStrings.refresh);
    expect(sales.total, 2400000);
    expect(api.attempts, isEmpty);
  });
  test('Sale units share the same stock limit', _testSharedStock);
}

void _checkoutTests() {
  testWidgets('Small checkout separates subtotal from the discounted amount', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sales = _SalesApi().controller(manager: true);
    addTearDown(() => Get.reset());
    await tester.runAsync(() async {
      await sales.load();
      await _addScannedUnits(sales);
    });
    await tester.pumpWidget(GetMaterialApp(home: CheckoutPage(sales: sales)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '2.000');
    await tester.pumpAndSettle();
    expect(find.text(InvoiceStrings.subtotal), findsOneWidget);
    expect(find.text('20.000 ${SalesStrings.currency}'), findsWidgets);
    expect(find.text(SalesStrings.amountDue), findsOneWidget);
    expect(find.text('18.000 ${SalesStrings.currency}'), findsWidgets);
  });
  testWidgets(
    'Confirmed checkout opens invoice without resubmitting',
    _invoiceLink,
  );
  test('Zero stock prevents adding from a barcode lookup', _testZeroStock);
  test(
    'Checkout conflict refreshes stock and keeps the cart',
    _testStockConflict,
  );
}

Future<void> _invoiceLink(WidgetTester tester) async {
  final api = _SalesApi();
  final sales = api.controller();
  addTearDown(() => Get.reset());
  await tester.runAsync(() async {
    await sales.load();
    await _addScannedUnits(sales);
    await sales.submit(SalePayment.cash);
  });
  _mockInvoice();
  await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
  await tester.pumpAndSettle();
  final result = Navigator.of(
    tester.element(find.byType(Scaffold)),
  ).push<bool>(MaterialPageRoute(builder: (_) => CheckoutPage(sales: sales)));
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final cleared = sales.pending.stream.firstWhere((value) => value == null);
    await tester.tap(find.text(SalesStrings.pendingRetry));
    await cleared.timeout(const Duration(seconds: 3));
  });
  await tester.pumpAndSettle();
  await _checkSuccessDialog(tester);
  expect(await result, isTrue);
  expect(api.attempts, hasLength(2));
}

void _mockInvoice() {
  final interceptor = InterceptorsWrapper(
    onRequest: (request, handler) {
      expect(request.uri.path, '${StringValue.apiOrdersPath}/7');
      handler.resolve(
        Response(
          requestOptions: request,
          statusCode: 200,
          data: {
            'orderId': '7',
            'orderCode': 'ORD7',
            'shiftId': 1,
            'cashierId': 1,
            'createdAt': '2026-12-19T03:00:00Z',
            'status': 'COMPLETED',
            'subtotal': 20000,
            'discountTotal': 0,
            'total': 20000,
            'items': [],
            'payments': [
              {'method': 'CASH', 'amount': 20000},
            ],
          },
        ),
      );
    },
  );
  BaseApi().dio.interceptors.insert(0, interceptor);
  addTearDown(() => BaseApi().dio.interceptors.remove(interceptor));
}

Future<void> _checkSuccessDialog(WidgetTester tester) async {
  expect(find.widgetWithText(BaseDialog, SalesStrings.success), findsOneWidget);
  final dialog = find.widgetWithText(Dialog, SalesStrings.success);
  expect(dialog, findsOneWidget);
  expect(find.text(SalesStrings.checkTitle), findsOneWidget);
  await tester.tapAt(const Offset(4, 4));
  await tester.pumpAndSettle();
  expect(dialog, findsOneWidget);
  await tester.tap(find.text(InvoiceStrings.view));
  await tester.pumpAndSettle();
  expect(find.byType(BottomSheet), findsOneWidget);
  expect(find.text('ORD7'), findsOneWidget);
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  expect(dialog, findsOneWidget);
  await tester.tap(find.text(SalesStrings.newOrder));
  await tester.pumpAndSettle();
  expect(dialog, findsNothing);
  expect(find.byType(CheckoutPage), findsNothing);
}

Future<void> _testSharedStock() async {
  final sales = _SalesApi().controller();
  await sales.load();
  final product = sales.products.single;
  expect(sales.add(product, product.units.last), isNull);

  final scanned = await sales.lookup('8931234567890');
  for (var i = 0; i < 4; i++) {
    expect(sales.add(scanned, scanned.units.single), isNull);
  }
  expect(
    sales.add(scanned, scanned.units.single),
    SalesStrings.insufficientStock,
  );
  expect(sales.cart[3]?.quantity, 4);
  expect(sales.cart[4]?.quantity, 1);
}

Future<void> _testZeroStock() async {
  final api = _SalesApi();
  final sales = api.controller();
  await sales.load();
  api.availableBaseQty = 0;

  final scanned = await sales.lookup('8931234567890');
  expect(scanned.availableBaseQty, 0);
  expect(
    sales.add(scanned, scanned.units.single),
    SalesStrings.insufficientStock,
  );
  expect(sales.cart, isEmpty);
}

Future<void> _testStockConflict() async {
  final api = _SalesApi(stockConflict: true);
  final sales = api.controller();
  await sales.load();
  await _addScannedUnits(sales);

  expect(await sales.submit(SalePayment.cash), isNull);
  expect(sales.checkoutError.value, _stockConflictMessage);
  expect(sales.cart[3]?.quantity, 2);
  expect(sales.products.single.availableBaseQty, 1);
  expect(sales.pending.value, isNull);
  expect(await api.repository.pending(1), isNull);

  final line = sales.cart[3]!;
  expect(sales.add(line.product, line.unit), SalesStrings.insufficientStock);
  expect(await sales.submit(SalePayment.cash), isNull);
  expect(api.attempts, hasLength(1));

  sales.remove(line);
  expect(await sales.submit(SalePayment.cash), isNotNull);
  expect(api.attempts, hasLength(2));
  expect(api.attempts.last.data['items'], [
    {'unit_id': 3, 'qty': 1},
  ]);
  expect(
    api.attempts.last.headers[StringValue.idempotencyHeader],
    isNot(api.attempts.first.headers[StringValue.idempotencyHeader]),
  );
}

Future<void> _testRetry() async {
  final api = _SalesApi();
  final sales = api.controller();
  await sales.load();
  await _addScannedUnits(sales);

  expect(await sales.submit(SalePayment.split, cash: 3000000), isNull);
  expect(api.attempts, isEmpty);
  expect(await sales.submit(SalePayment.vietQr), isNull);
  expect(sales.pending.value, isNotNull);
  _checkInitialRequest(api.attempts.single);

  await Hive.close();
  final anotherAccount = api.controller(accountId: 2);
  await anotherAccount.load();
  expect(anotherAccount.pending.value, isNull);

  final reopened = api.controller();
  await reopened.load();
  expect(
    reopened.pending.value?.key,
    api.attempts.single.headers[StringValue.idempotencyHeader],
  );
  expect(await reopened.submit(SalePayment.bank), isNull);
  await _completeRetry(reopened, api);
}

Future<void> _completeRetry(SalesController reopened, _SalesApi api) async {
  expect(reopened.pending.value?.qr?.data.id, '7');
  expect(await reopened.checkQr(), isNull);
  expect(api.attempts.first.uri.path, StringValue.apiVietQrPath);
  await Hive.close();
  final restored = api.controller();
  await restored.load();
  expect(restored.pending.value?.qr?.data.id, '7');
  api.qrStatus = 'COMPLETED';
  final receipt = await restored.checkQr();
  expect(api.attempts, hasLength(2));
  expect(api.attempts.last.headers, api.attempts.first.headers);
  expect(api.attempts.last.data, api.attempts.first.data);
  expect(receipt?.id, '7');
  expect(receipt?.total, 2000000);
  expect(restored.pending.value, isNull);
  expect(await api.repository.pending(1), isNull);
}

Future<void> _scannerLayout(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final sales = _SalesApi().controller();
  await tester.runAsync(sales.load);
  for (final size in [const Size(390, 844), const Size(320, 568)]) {
    tester.view.physicalSize = size;
    await tester.pumpWidget(
      MaterialApp(home: SaleLookupPage(sales: sales, scanOnOpen: true)),
    );
    await tester.pump();
    _expectScanGeometry(tester, size);
    expect(tester.takeException(), isNull);
  }
  await tester.tap(find.text(SalesStrings.barcodeHint));
  await tester.pump();
  tester.view.viewInsets = const FakeViewPadding(bottom: 260);
  addTearDown(tester.view.resetViewInsets);
  await tester.pump();
  expect(find.byType(TextField).hitTestable(), findsOneWidget);
  expect(tester.takeException(), isNull);
}

void _expectScanGeometry(WidgetTester tester, Size size) {
  final camera = tester.getRect(find.byType(MobileScanner));
  final guide = tester.getRect(find.text(SalesStrings.guide));
  final hint = tester.getRect(find.text(SalesStrings.barcodeHint));
  final button = tester.getRect(
    find.widgetWithText(BaseButton, SalesStrings.searchByName),
  );
  expect(camera, Offset.zero & size);
  final frame = tester
      .widget<MobileScanner>(find.byType(MobileScanner))
      .scanWindow!;
  expect(frame.center.dx, closeTo(size.width / 2, 1));
  expect(guide.top, greaterThan(frame.bottom));
  expect((frame.top + guide.bottom) / 2, closeTo(size.height / 2, 16));
  expect(guide.bottom, lessThan(hint.top));
  expect(hint.bottom, lessThan(button.top));
  expect(size.height - button.bottom, closeTo(20, 1));
}

Future<void> _testLookup(WidgetTester tester) async {
  final api = _SalesApi();
  await tester.runAsync(() => api.repository.pending(1));
  final sales = Get.put(api.controller());
  addTearDown(() => Get.reset());
  await tester.pumpWidget(const MaterialApp(home: SalesPage()));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip(SalesStrings.barcodeTitle));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), '000');
  await tester.pump();
  final lookup = find.widgetWithText(BaseButton, SalesStrings.barcodeTitle);
  _expectLookupStyle(tester, lookup);
  await tester.tap(lookup);
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.notFound), findsOneWidget);
  expect(
    find.widgetWithText(BaseDialog, SalesStrings.notFound),
    findsOneWidget,
  );
  await tester.tap(find.text(SalesStrings.tryAnother));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), '8931234567890');
  await tester.pump();
  await tester.tap(lookup);
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.found), findsOneWidget);
  await tester.ensureVisible(
    find.widgetWithText(BaseButton, 'Thêm 1 chai vào giỏ'),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Thêm 1 chai vào giỏ'));
  await tester.pumpAndSettle();
  expect(sales.cart[3]?.quantity, 1);
  await tester.tap(find.text(SalesStrings.checkout));
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.payment), findsOneWidget);
}

void _expectLookupStyle(WidgetTester tester, Finder lookup) {
  final face = find.descendant(of: lookup, matching: find.byType(Ink));
  final label = find.descendant(
    of: lookup,
    matching: find.text(SalesStrings.barcodeTitle),
  );
  expect(
    (tester.widget<Ink>(face).decoration as BoxDecoration).boxShadow,
    isNull,
  );
  expect(tester.getCenter(label).dy, closeTo(tester.getCenter(face).dy, 0.5));
}

Future<void> _testScanToCart(WidgetTester tester) async {
  final api = _SalesApi();
  await tester.runAsync(() => api.repository.pending(1));
  final sales = Get.put(api.controller());
  addTearDown(() => Get.reset());
  await tester.pumpWidget(const MaterialApp(home: SalesPage()));
  await tester.pumpAndSettle();

  await _returnScannedCode(tester, '8931234567890');
  expect(sales.cart[3]?.quantity, 1);
  expect(find.textContaining(SalesStrings.addedToCart), findsOneWidget);

  await _returnScannedCode(tester, '8931234567890');
  expect(sales.cart[3]?.quantity, 2);
  expect(sales.cart[4], isNull);

  await tester.tap(find.text(SalesStrings.checkout));
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.payment), findsOneWidget);
}

Future<void> _returnScannedCode(WidgetTester tester, String code) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  try {
    await tester.tap(find.byTooltip(SalesStrings.scan).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final scanner = tester.widget<MobileScanner>(find.byType(MobileScanner));
    scanner.onDetect!(
      BarcodeCapture(
        barcodes: [Barcode(format: BarcodeFormat.ean13, rawValue: code)],
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.widgetWithText(BaseButton, 'Thêm 1 chai vào giỏ'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thêm 1 chai vào giỏ'));
    await tester.pumpAndSettle();
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}

Future<void> _addScannedUnits(SalesController sales) async {
  final product = await sales.lookup('8931234567890');
  expect(sales.add(product, product.units.single), isNull);
  expect(sales.add(product, product.units.single), isNull);
}

void _checkInitialRequest(RequestOptions request) {
  expect(
    request.headers[StringValue.idempotencyHeader],
    matches(
      RegExp(
        r'^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$',
      ),
    ),
  );
  expect(request.data, {
    'shiftId': 4,
    'items': [
      {'unit_id': 3, 'qty': 2},
    ],
    'payments': [
      {'method': 'BANK', 'amount': 20000},
    ],
  });
}

class _PollingApi extends _SalesApi {
  @override
  SalesRepository get repository => _PollingRepository(dio);
}

class _PollingRepository extends SalesRepository {
  _PollingRepository(super.dio);

  // The widget clock cannot advance Hive file I/O during a timer callback.
  @override
  Future<void> clear(int accountId) async {}
}

class _SalesApi {
  _SalesApi({this.openShift = true, this.stockConflict = false}) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _handle,
        onError: BaseErrorResponse.handle,
      ),
    );
  }

  final bool openShift;
  final bool stockConflict;
  String qrStatus = 'PENDING_PAYMENT';
  String qrOrderId = '7';
  bool forbidden = false;
  int availableBaseQty = 10;
  String price = '10000.00';
  final dio = Dio(BaseOptions(baseUrl: 'https://sales.example.test'));
  final paths = <String>[];
  final attempts = <RequestOptions>[];
  Completer<VoidCallback>? holdCheckout;

  Map<String, Object> get product => {
    ..._testProduct,
    'units': [
      {..._testUnit, 'price': price},
      _testPack,
    ],
    'available_base_qty': availableBaseQty,
  };

  SalesRepository get repository => SalesRepository(dio);

  SalesController controller({int accountId = 1, bool manager = false}) {
    final auth = _CashierAuth(accountId, manager);
    return SalesController(
      repository,
      ProductRepository(dio),
      ShiftRepository(dio),
      auth,
      SessionGuard(auth),
    );
  }

  void _handle(RequestOptions request, RequestInterceptorHandler handler) {
    final path = request.uri.path;
    paths.add(path);
    switch (path) {
      case StringValue.apiCurrentShiftPath:
        _reply(request, handler, openShift ? _testShift : null);
      case StringValue.apiProductsPath:
        _reply(request, handler, {
          'rows': [product],
          'page': 1,
          'pageSize': 100,
          'hasMore': false,
        });
      case '${StringValue.apiProductBarcodePath}/8931234567890':
        _reply(request, handler, {...product, 'unit': _testUnit});
      case '${StringValue.apiProductBarcodePath}/000':
        handler.reject(
          DioException.badResponse(
            statusCode: 404,
            requestOptions: request,
            response: Response(requestOptions: request, statusCode: 404),
          ),
        );
      case StringValue.apiVietQrPath:
        _checkout(request, handler);
      case '${StringValue.apiVietQrPath}/7/status':
      case '${StringValue.apiVietQrPath}/7/cancel':
      case '${StringValue.apiVietQrPath}/25/status':
        _reply(request, handler, _qrResponse(path));
      case '${StringValue.apiVietQrPath}/25/cancel':
        _rejectCancel(request, handler);
      case StringValue.apiCheckoutPath:
        _checkout(request, handler);
      default:
        throw StateError(path);
    }
  }

  Map<String, Object> _qrResponse(String path) => {
    'orderId': qrOrderId,
    'status': path.endsWith('/cancel') ? 'CANCELLED' : qrStatus,
    if (qrStatus == 'COMPLETED') ...{
      'success': true,
      'orderCode': 'ORD-$qrOrderId',
      'paidAt': '2026-12-25T15:10:11.681Z',
      'providerTxId': 'sepay:test',
    },
  };

  void _rejectCancel(
    RequestOptions request,
    RequestInterceptorHandler handler,
  ) {
    handler.reject(
      DioException.badResponse(
        statusCode: 409,
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: 409,
          data: {'message': 'Cannot cancel'},
        ),
      ),
      true,
    );
  }

  void _checkout(RequestOptions request, RequestInterceptorHandler handler) {
    attempts.add(request);
    if (holdCheckout case final hold?) {
      hold.complete(
        () => _reply(request, handler, _receipt(request), status: 201),
      );
      return;
    }
    if (forbidden) {
      handler.reject(
        DioException.badResponse(
          statusCode: 403,
          requestOptions: request,
          response: Response(
            requestOptions: request,
            statusCode: 403,
            data: {'message': 'Forbidden'},
          ),
        ),
        true,
      );
      return;
    }
    _checkoutResult(request, handler);
  }

  void _checkoutResult(
    RequestOptions request,
    RequestInterceptorHandler handler,
  ) {
    if (attempts.length == 1 && stockConflict) {
      availableBaseQty = 1;
      handler.reject(
        DioException.badResponse(
          statusCode: 409,
          requestOptions: request,
          response: Response(
            requestOptions: request,
            statusCode: 409,
            data: {'message': _stockConflictMessage},
          ),
        ),
        true,
      );
      return;
    }
    if (attempts.length == 1) {
      handler.reject(
        DioException.connectionError(
          requestOptions: request,
          reason: 'Connection lost',
        ),
      );
      return;
    }
    _reply(request, handler, _receipt(request), status: 201);
  }

  Map<String, Object> _receipt(RequestOptions request) => {
    'orderId': qrOrderId,
    'orderCode': 'ORD-$qrOrderId',
    if (request.uri.path == StringValue.apiVietQrPath) ...{
      'paymentCode': 'MM123',
      'status': 'PENDING_PAYMENT',
      'bankAmount': ((request.data as Map)['payments'] as List).firstWhere(
        (p) => (p as Map)['method'] == 'BANK',
      )['amount'],
      'expiresAt': '2030-01-01T00:00:00Z',
      'qrUrl': 'https://img.vietqr.io/image/test.png',
    },
    'total': stockConflict ? 10000 : 20000,
  };

  void _reply(
    RequestOptions request,
    RequestInterceptorHandler handler,
    Object? data, {
    int status = 200,
  }) {
    handler.resolve(
      Response(requestOptions: request, statusCode: status, data: data),
    );
  }
}

class _CashierAuth extends AuthService {
  _CashierAuth(this.accountId, this.manager);
  final bool manager;

  final int accountId;

  @override
  LoginResponse getToken() => LoginResponse(
    accessToken: 'test',
    user: User(id: accountId, role: manager ? 'MANAGER' : 'CASHIER'),
  );

  @override
  bool isAccessTokenValid(String token) => true;
}

const _testShift = {
  'shiftId': 4,
  'openingCash': 100000,
  'openedAt': '2026-12-08T02:00:00.000Z',
};
const _testUnit = {
  'id': 3,
  'unit_name': 'chai',
  'conversion_rate': 1,
  'price': '10000.00',
  'barcode': '8931234567890',
};
const _testPack = {
  'id': 4,
  'unit_name': 'lốc',
  'conversion_rate': 6,
  'price': '55000.00',
  'barcode': null,
};
const _testProduct = {
  'id': 1,
  'sku': 'NUOC500',
  'name': 'Nước suối 500 ml',
  'base_unit': 'chai',
  'units': [_testUnit, _testPack],
};
const _stockConflictMessage = 'Số lượng vượt tồn kho có thể bán.';

const _salesSizes = [
  Size(320, 568),
  Size(360, 740),
  Size(393, 851),
  Size(430, 932),
];

Future<SalesController> _openPayment(WidgetTester tester, _SalesApi api) async {
  final sales = api.controller();
  await tester.runAsync(() async {
    await sales.load();
    await _addScannedUnits(sales);
  });
  await tester.pumpWidget(MaterialApp(home: CheckoutPage(sales: sales)));
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.vietQr), findsNothing);
  expect(find.text(SalesStrings.manualTransfer), findsNothing);
  await _tapMethod(tester, SalesStrings.bank);
  expect(find.text(SalesStrings.transferQrHint), findsOneWidget);
  return sales;
}

Future<void> _tapMethod(WidgetTester tester, String name) async {
  final button = find.widgetWithText(BaseButton, name);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _splitValidation(WidgetTester tester) async {
  final api = _SalesApi();
  await _openPayment(tester, api);
  await _tapMethod(tester, SalesStrings.split);
  final field = find.byType(TextFormField);
  final pay = find.textContaining(SalesStrings.pay);
  for (final input in ['', '0', '20000', 'abc']) {
    await tester.enterText(field, input);
    await tester.pumpAndSettle();
    expect(find.text(SalesStrings.splitHint), findsNothing);
    await tester.ensureVisible(pay);
    await tester.pumpAndSettle();
    await tester.tap(pay);
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(TextFormField, SalesStrings.splitHint),
      findsOneWidget,
    );
    expect(find.byType(Dialog), findsNothing);
    expect(api.attempts, isEmpty);
  }
  await tester.enterText(field, '10000');
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.splitHint), findsNothing);
  expect(find.textContaining(SalesStrings.matched), findsOneWidget);
}

Future<Finder> _cashAction(WidgetTester tester) async {
  await _tapMethod(tester, SalesStrings.cash);
  final pay = find.textContaining(SalesStrings.pay);
  await tester.ensureVisible(pay);
  await tester.pumpAndSettle();
  return pay;
}

Future<void> _waitingCheckout(WidgetTester tester) async {
  final api = _SalesApi();
  final sales = await _openPayment(tester, api);
  final pay = await _cashAction(tester);
  late VoidCallback confirm;
  await tester.runAsync(() async {
    final hold = Completer<VoidCallback>();
    api.holdCheckout = hold;
    await tester.tap(pay);
    confirm = await hold.future.timeout(const Duration(seconds: 3));
  });
  await tester.pump();
  expect(find.text(SalesStrings.processing), findsOneWidget);
  await _checkPaymentLoading(tester);
  expect(find.text(SalesStrings.payment), findsOneWidget);
  expect(find.text(SalesStrings.pendingTitle), findsNothing);
  expect(find.text(SalesStrings.success), findsNothing);
  await tester.tapAt(tester.getCenter(pay));
  expect(api.attempts, hasLength(1));
  await tester.runAsync(() async {
    final done = sales.isLoadingOverlay.stream.firstWhere((busy) => !busy);
    confirm();
    await done.timeout(const Duration(seconds: 3));
  });
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.processing), findsNothing);
  expect(find.text(SalesStrings.processingHint), findsNothing);
  expect(find.widgetWithText(BaseDialog, SalesStrings.success), findsOneWidget);
  expect(find.text(SalesStrings.pendingTitle), findsNothing);
  expect(api.attempts, hasLength(1));
}

Future<void> _checkPaymentLoading(WidgetTester tester) async {
  final panel = find.widgetWithText(BaseDialog, SalesStrings.processing);
  final spinner = find.descendant(
    of: panel,
    matching: find.byType(CircularProgressIndicator),
  );
  expect(
    tester.widget<CircularProgressIndicator>(spinner).color,
    BaseColor.tetBurgundy,
  );
  expect(find.text(SalesStrings.processingHint), findsOneWidget);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  for (final size in _salesSizes) {
    tester.view.physicalSize = size;
    for (final scale in [1.0, 1.3]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pump();
      expect(tester.getTopLeft(spinner).dy, greaterThan(0));
      expect(
        tester.getBottomLeft(find.text(SalesStrings.processingHint)).dy,
        lessThan(size.height),
      );
      expect(tester.takeException(), isNull);
    }
  }
}

Future<void> _rejectedCheckout(WidgetTester tester) async {
  final api = _SalesApi()..forbidden = true;
  final sales = await _openPayment(tester, api);
  final pay = await _cashAction(tester);
  await tester.runAsync(() async {
    final done = sales.isLoadingOverlay.stream.firstWhere((busy) => !busy);
    await tester.tap(pay);
    await done.timeout(const Duration(seconds: 3));
  });
  await tester.pumpAndSettle();
  expect(find.widgetWithText(BaseDialog, 'Forbidden'), findsOneWidget);
  expect(find.text(SalesStrings.success), findsNothing);
  expect(sales.cart, isNotEmpty);
  expect(sales.pending.value, isNull);
}

Future<void> _transferRequest(WidgetTester tester, bool manual) async {
  final api = _SalesApi();
  final sales = await _openPayment(tester, api);
  if (manual) await _tapMethod(tester, SalesStrings.manualTransfer);
  final label = manual ? SalesStrings.manualReceived : SalesStrings.createQr;
  final action = find.textContaining(label);
  await tester.ensureVisible(action);
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final completed = sales.isLoadingOverlay.stream.firstWhere(
      (loading) => !loading && sales.pending.value != null,
    );
    await tester.tap(action);
    await completed.timeout(const Duration(seconds: 3));
  });
  await tester.pumpAndSettle();
  final request = api.attempts.single;
  expect(
    request.uri.path,
    manual ? StringValue.apiCheckoutPath : StringValue.apiVietQrPath,
  );
  expect(request.data['payments'], [
    {'method': 'BANK', 'amount': 20000},
  ]);
  expect(sales.pending.value?.useQr, !manual);
  expect(find.text(SalesStrings.unconfirmed), findsOneWidget);
  expect(find.text(SalesStrings.manualTransfer), findsNothing);
}

Future<void> _transferSizes(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await _openPayment(tester, _SalesApi());
  for (final size in _salesSizes) {
    tester.view.physicalSize = size;
    for (final scale in [1.0, 1.3]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpAndSettle();
      await _tapMethod(tester, SalesStrings.manualTransfer);
      expect(find.text(SalesStrings.manualHint), findsOneWidget);
      await _tapMethod(tester, SalesStrings.split);
      expect(find.text(SalesStrings.transferMode), findsNothing);
      expect(find.text(SalesStrings.cashAmount), findsOneWidget);
      await _tapMethod(tester, SalesStrings.cash);
      await _tapMethod(tester, SalesStrings.bank);
      expect(find.text(SalesStrings.transferQrHint), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  }
}

void _bankTests() {
  testWidgets(
    'Transfer defaults to VietQR',
    (tester) => _transferRequest(tester, false),
  );
  testWidgets(
    'Manual transfer uses POS checkout',
    (tester) => _transferRequest(tester, true),
  );
  testWidgets('Transfer options fit and reset at all sizes', _transferSizes);
  test(
    'VietQR payments require whole VND and never use direct checkout',
    () async {
      final api = _SalesApi();
      final sales = api.controller(manager: true);
      await sales.load();
      await _addScannedUnits(sales);
      await sales.submit(SalePayment.vietQr, discount: '0,50', reason: 'Promo');
      expect(sales.checkoutError.value, SalesStrings.qrInvalid);
      expect(api.attempts, isEmpty);
      await sales.submit(SalePayment.vietQr);
      expect(api.attempts.single.uri.path, StringValue.apiVietQrPath);
      expect(api.attempts.single.data['payments'], [
        {'method': 'BANK', 'amount': 20000},
      ]);
      expect(sales.pending.value?.useQr, isTrue);
    },
  );

  test('Restoring older attempts preserves the original POS endpoint', () {
    final attempt = SaleAttempt.decode(
      '{"key":"existing","payload":{"payments":[{"method":"BANK","amount":5000}]}}',
    );
    expect(attempt.useQr, isFalse);
    expect(attempt.total, 500000);
  });
}
