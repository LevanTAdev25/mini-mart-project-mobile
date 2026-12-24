import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/features/invoice/invoice_pdf.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/invoice/repository/invoice_repository.dart';

const order = {
  'orderId': '42',
  'orderCode': 'ORD42',
  'createdAt': '2026-12-18T17:10:00.000Z',
  'cashierId': 14,
  'shiftId': 7,
  'status': 'COMPLETED',
  'subtotal': '20000.50',
  'discountTotal': '0.50',
  'total': '20000.00',
  'items': [
    {
      'productName': 'Nước suối',
      'unitName': 'chai',
      'qty': 2,
      'unitPrice': '10000.25',
      'lineTotal': '20000.50',
    },
  ],
  'payments': [
    {'method': 'CASH', 'amount': '5000.00'},
    {'method': 'BANK', 'amount': '15000.00'},
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Refund once and reload the order status', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    var returns = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          if (o.method == 'POST') {
            expect(o.uri.path, '/api/orders/42/return');
            returns++;
          }
          h.resolve(
            Response(
              requestOptions: o,
              statusCode: 200,
              data: {...order, if (returns > 0) 'status': 'REFUNDED'},
            ),
          );
        },
      ),
    );
    final c = InvoiceController(
      InvoiceRepository(dio),
      orderId: '42',
      canRefund: true,
    );
    await c.reload();
    expect(await c.refund(c.detail.value!), InvoiceStrings.refunded);
    expect(c.refundable, isFalse);
    await c.refund(c.detail.value!);
    expect(returns, 1);
  });
  test('Read decimal prices, Vietnam date and split payments', () {
    final data = Invoice.parse(order, expectedId: '42');
    expect(data.items.single.price, 1000025);
    expect(data.discount, 50);
    expect(data.payments.last.amount, 1500000);
    expect(InvoiceStrings.time(data.createdAt), '19/12/2026 · 00:10');
    expect(() => Invoice.parse(order, expectedId: '2'), throwsFormatException);
    expect(
      () => Invoice.parse({...order, 'items': null}, expectedId: '42'),
      throwsFormatException,
    );
  });
  test('Status filters reset paging and apply to all pages', () async {
    final requests = <Uri>[];
    final repository = InvoiceRepository(_historyApi(requests));
    final controller = InvoiceController(repository);
    await controller.selectFilter(InvoiceFilter.completed);
    await controller.more();
    expect(requests.last.queryParameters['page'], '2');
    expect(requests.last.queryParameters['status'], 'COMPLETED');
    await controller.selectFilter(InvoiceFilter.refunded);
    expect(requests.last.queryParameters['page'], '1');
    expect(requests.last.queryParameters['status'], 'REFUNDED');
    final count = requests.length;
    await controller.selectFilter(InvoiceFilter.refunded);
    expect(requests, hasLength(count));
    expect(requests.last.queryParameters.containsKey('shiftId'), isFalse);
    await controller.selectFilter(InvoiceFilter.cancelled);
    await controller.more();
    expect(requests.last.queryParameters['page'], '2');
    expect(requests.last.queryParameters['status'], 'CANCELLED');
    await controller.selectFilter(InvoiceFilter.all);
    expect(requests.last.queryParameters['page'], '1');
    await controller.more();
    expect(requests.last.queryParameters['page'], '2');
    expect(requests.last.queryParameters.containsKey('status'), isFalse);
    expect(requests.last.queryParameters.containsKey('shiftId'), isFalse);
    await repository.history(1, shiftId: 7, status: 'COMPLETED');
    expect(requests.last.queryParameters['shiftId'], '7');
  });
  test('History keeps dates, removes duplicates and resets pages', _history);
  test('PDF sends Vietnamese item details and handles cancellation', _pdf);
  test('Retry after 404 only fetches the same invoice', _retryDetail);
}

Future<void> _retryDetail() async {
  final dio = Dio(BaseOptions(baseUrl: 'https://test.invalid'));
  final calls = <String>[];
  dio.interceptors.add(
    InterceptorsWrapper(
      onError: BaseErrorResponse.handle,
      onRequest: (options, handler) {
        calls.add('${options.method} ${options.uri.path}');
        if (calls.length == 1) {
          handler.reject(
            DioException.badResponse(
              statusCode: 404,
              requestOptions: options,
              response: Response(requestOptions: options, statusCode: 404),
            ),
            true,
          );
          return;
        }
        handler.resolve(
          Response(requestOptions: options, statusCode: 200, data: order),
        );
      },
    ),
  );
  final controller = InvoiceController(InvoiceRepository(dio), orderId: '42');
  await controller.reload();
  expect(controller.error.value, InvoiceStrings.unavailable);
  expect(controller.detail.value, isNull);
  await controller.retry();
  expect(calls, ['GET /api/orders/42', 'GET /api/orders/42']);
  expect(controller.error.value, isNull);
  expect(controller.detail.value?.code, 'ORD42');
}

Dio _historyApi(List<Uri> requests) {
  final dio = Dio(BaseOptions(baseUrl: 'https://test.invalid'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        requests.add(options.uri);
        final page = int.parse(options.uri.queryParameters['page']!);
        handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: {
              'rows': [
                order,
                if (page == 2) {...order, 'orderId': '41'},
              ],
              'page': page,
              'pageSize': 20,
              'hasMore': page == 1,
            },
          ),
        );
      },
    ),
  );
  return dio;
}

Future<void> _history() async {
  final requests = <Uri>[];
  final controller = InvoiceController(
    InvoiceRepository(_historyApi(requests)),
  );
  await controller.filter(
    DateTimeRange(start: DateTime(2026, 12, 1), end: DateTime(2026, 12, 19)),
  );
  await controller.more();
  await controller.more();
  expect(requests.length, 2);
  expect(requests.last.path, '/api/orders');
  expect(requests.last.queryParameters, {
    'from': '2026-12-01',
    'to': '2026-12-19',
    'page': '2',
    'pageSize': '20',
  });
  expect(controller.rows.map((e) => e.id), ['42', '41']);
  await controller.filter(null);
  expect(requests.last.queryParameters, {'page': '1', 'pageSize': '20'});
  expect(controller.rows.length, 1);
}

Future<void> _pdf() async {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(InvoicePdf.channel, (call) async {
    expect(call.method, 'save');
    expect(call.arguments['name'], 'MiniMart-42.pdf');
    expect(call.arguments['text'], contains('Nước suối'));
    expect(call.arguments['text'], contains('2 chai × 10.000,25 đ'));
    expect(call.arguments['text'], contains('Chuyển khoản    15.000 đ'));
    return false;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(InvoicePdf.channel, null),
  );
  expect(
    await InvoicePdf.save(Invoice.parse(order, expectedId: '42')),
    isFalse,
  );
}
