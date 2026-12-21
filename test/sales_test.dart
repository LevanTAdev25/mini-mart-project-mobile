import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/sales/view/checkout_page.dart';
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
    'Scanning adds the matched unit immediately and updates the cart',
    _testScanToCart,
  );

  test(
    'Split checkout preserves its UUID and payload after a lost response and restart',
    _testRetry,
  );

  test('Discount is validated and persisted with split payment', () async {
    final api = _SalesApi();
    final sales = api.controller();
    await sales.load();
    await _addScannedUnits(sales);
    await sales.submit(SalePayment.cash, discount: '20001');
    expect(api.attempts, isEmpty);
    await sales.submit(SalePayment.split, cash: 700000, discount: '2.000');
    final saved = SaleAttempt.decode(sales.pending.value!.encode());
    expect(saved.discount, 200000);
    expect(saved.total, 1800000);
    expect(saved.payments.last.$2, 1100000);
  });
  test('Sale units share the same stock limit', _testSharedStock);
  testWidgets('Small checkout separates subtotal from the discounted amount', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sales = _SalesApi().controller();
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
    expect(find.text('20.000 ${SalesStrings.currency}'), findsOneWidget);
    expect(find.text(SalesStrings.amountDue), findsOneWidget);
    expect(find.text('18.000 ${SalesStrings.currency}'), findsOneWidget);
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
  await tester.pumpWidget(
    GetMaterialApp(
      home: CheckoutPage(sales: sales),
      getPages: [
        GetPage(
          name: AppPages.invoiceDetail,
          page: () => Scaffold(body: Text(Get.arguments as String)),
        ),
      ],
    ),
  );
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final cleared = sales.pending.stream.firstWhere((value) => value == null);
    await tester.tap(find.text(SalesStrings.pendingRetry));
    await cleared.timeout(const Duration(seconds: 3));
  });
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.success), findsOneWidget);
  await tester.tap(find.text(InvoiceStrings.view));
  await tester.pumpAndSettle();
  expect(find.text('7'), findsOneWidget);
  expect(api.attempts, hasLength(2));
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
  api.availableBaseQty = 1;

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
  expect(await sales.submit(SalePayment.split, cash: 700000), isNull);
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
  final receipt = await reopened.submit(SalePayment.bank);
  expect(api.attempts.last.headers, api.attempts.first.headers);
  expect(api.attempts.last.data, api.attempts.first.data);
  expect(receipt?.id, '7');
  expect(receipt?.total, 2000000);
  expect(reopened.pending.value, isNull);
  expect(await api.repository.pending(1), isNull);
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
  final lookup = find.widgetWithText(FilledButton, SalesStrings.barcodeTitle);
  await tester.tap(lookup);
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.notFound), findsOneWidget);
  await tester.tap(find.text(SalesStrings.tryAnother));
  await tester.enterText(find.byType(TextField), '8931234567890');
  await tester.pump();
  await tester.tap(lookup);
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.found), findsOneWidget);
  await tester.tap(find.text('Thêm 1 chai vào giỏ'));
  await tester.pumpAndSettle();
  expect(sales.cart[3]?.quantity, 1);
  await tester.tap(find.textContaining('Giỏ hàng · 1'));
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

  await tester.tap(find.textContaining('${SalesStrings.cart} · 2'));
  await tester.pumpAndSettle();
  expect(find.text(SalesStrings.payment), findsOneWidget);
}

Future<void> _returnScannedCode(WidgetTester tester, String code) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  try {
    await tester.tap(find.widgetWithText(FilledButton, SalesStrings.scan));
    await tester.pump();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pop(code);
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
      {'method': 'CASH', 'amount': 7000},
      {'method': 'BANK', 'amount': 13000},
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
  int availableBaseQty = 10;
  final dio = Dio(BaseOptions(baseUrl: 'https://sales.example.test'));
  final paths = <String>[];
  final attempts = <RequestOptions>[];

  Map<String, Object> get product => {
    ..._testProduct,
    'available_base_qty': availableBaseQty,
  };

  SalesRepository get repository => SalesRepository(dio);

  SalesController controller({int accountId = 1}) {
    final auth = _CashierAuth(accountId);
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
        _reply(request, handler, [product]);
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
      case StringValue.apiCheckoutPath:
        _checkout(request, handler);
      default:
        throw StateError(path);
    }
  }

  void _checkout(RequestOptions request, RequestInterceptorHandler handler) {
    attempts.add(request);
    if (attempts.length == 1 && stockConflict) {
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
    _reply(request, handler, {
      'orderId': '7',
      'orderCode': 'ORD-7',
      'total': stockConflict ? 10000 : 20000,
    }, status: 201);
  }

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
  _CashierAuth(this.accountId);

  final int accountId;

  @override
  LoginResponse getToken() => LoginResponse(
    accessToken: 'test',
    user: User(id: accountId, role: 'CASHIER'),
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
