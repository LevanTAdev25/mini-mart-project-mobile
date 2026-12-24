import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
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
  _discountTest();
  _zeroTest();
  _pendingTests();
  _priceTests();
  _checkoutTests();
  _bankTests();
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

void _pendingTests() {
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
  await tester.tap(lookup);
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.notFound), findsOneWidget);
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
  bool forbidden = false;
  int availableBaseQty = 10;
  String price = '10000.00';
  final dio = Dio(BaseOptions(baseUrl: 'https://sales.example.test'));
  final paths = <String>[];
  final attempts = <RequestOptions>[];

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
        _reply(request, handler, {
          'orderId': '7',
          'status': path.endsWith('/cancel') ? 'CANCELLED' : qrStatus,
        });
      case StringValue.apiCheckoutPath:
        _checkout(request, handler);
      default:
        throw StateError(path);
    }
  }

  void _checkout(RequestOptions request, RequestInterceptorHandler handler) {
    attempts.add(request);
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
    'orderId': '7',
    'orderCode': 'ORD-7',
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

void _bankTests() {
  test(
    'Bank payments require whole VND and never use direct checkout',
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
