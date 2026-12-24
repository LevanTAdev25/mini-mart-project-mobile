import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/features/sales_report/repository/sales_report_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_mart_flutter/features/sales_report/model/report_period.dart';
import 'package:mini_mart_flutter/features/sales_report/model/sales_report.dart';

void main() {
  test(
    'Shift report accepts nullable losses and top products use net sales',
    () {
      final data = parseReport({
        'groupBy': 'shift',
        'rows': [
          {
            'bucket': 3,
            'orderCount': 1,
            'ordersWithoutCost': 0,
            'cogs': 1,
            'grossProfit': 4,
            'revenue': 5,
            'inventoryLoss': null,
            'netProfitEstimate': null,
            'refundedCount': 2,
            'refundedTotal': '2.35',
          },
        ],
      }, ReportGroup.shift);
      expect(data.rows.single.refundedTotal, 235);
      expect(data.rows.single.refundedCount, 2);
      expect(data.rows.single.inventoryLoss, isNull);
      expect(data.rows.single.netProfit, isNull);
      final product = parseBestSeller({
        'name': 'Milk',
        'totalBaseQty': 1,
        'grossRevenue': 10,
        'netRevenue': 8,
      });
      expect(product.grossRevenue, 1000);
      expect(product.revenue, 800);
    },
  );
  test('Top products uses only dates, Excel keeps the sales filters', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    final repo = SalesReportRepository(dio);
    final filter = currentMonth(DateTime.utc(2026, 12));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          if (o.path.endsWith('/export')) {
            expect(o.queryParameters, filter.query);
            expect(o.responseType, ResponseType.bytes);
            return h.resolve(
              Response(
                requestOptions: o,
                statusCode: 200,
                data: <int>[80, 75, 3, 4],
              ),
            );
          }
          expect(o.queryParameters.containsKey('groupBy'), isFalse);
          expect(o.queryParameters['sortBy'], 'qty');
          h.resolve(
            Response(
              requestOptions: o,
              statusCode: 200,
              data: <String, dynamic>{
                'rows': [
                  {'name': 'Milk', 'totalBaseQty': 2, 'revenue': '5.35'},
                ],
              },
            ),
          );
        },
      ),
    );
    expect((await repo.top(filter, true)).single.revenue, 535);
    expect(await repo.export(filter), hasLength(4));
  });
  test('Chart windows fill the days and months without orders', () {
    final end = DateTime(2026, 12, 2);
    final days = reportWindow(ReportGroup.day, end);
    expect(days.query['from'], '2026-11-26');
    final months = reportWindow(ReportGroup.month, end);
    expect(months.query['from'], '2026-07-01');
    expect(months.query['to'], '2026-12-31');
    final SalesReport none = (rows: const [], orders: 0, revenue: 0);
    final points = dayPoints(none, end);
    expect(points, hasLength(7));
    expect(points.first.label, '26/11');
    expect(points.last.row.revenue, 0);
    expect(monthPoints(none, end).map((p) => p.label).first, 'T7');
  });
  test('Shift chart keeps the five latest shifts in order', () {
    ReportRow row(int id) => (
      bucket: '$id',
      orders: 1,
      revenue: id,
      cost: 0,
      profit: id,
      missing: 0,
      refundedCount: null,
      refundedTotal: null,
      inventoryLoss: null,
      netProfit: null,
    );
    final points = shiftPoints((
      rows: [
        for (final id in [9, 3, 12, 8, 11, 10]) row(id),
      ],
      orders: 6,
      revenue: 53,
    ), const {});
    expect(points.map((p) => p.label), ['#08', '#09', '#10', '#11', '#12']);
  });
  test('A date range cannot be combined with shift ID', () {
    final ReportFilter mixed = (
      from: DateTime(2026),
      to: DateTime(2026),
      shiftId: '1',
      group: ReportGroup.day,
    );
    expect(mixed.validationError, isNotNull);
  });
  test('Vietnam month changes at 17:00 UTC including leap years', () {
    expect(currentMonth(DateTime.utc(2024, 1, 31, 17)).query, {
      'from': '2024-02-01',
      'to': '2024-02-29',
      'groupBy': 'day',
    });
  });
  test('Reject reversed dates and invalid shifts', () {
    final reversed = (
      from: DateTime(2026, 12, 9),
      to: DateTime(2026, 12, 8),
      shiftId: '',
      group: ReportGroup.month,
    );
    expect(reversed.validationError, isNotNull);
    for (final id in ['', '0', '-1', 'abc']) {
      final ReportFilter filter = (
        from: null,
        to: null,
        shiftId: id,
        group: ReportGroup.shift,
      );
      expect(filter.validationError, isNotNull);
    }
  });
  test('Keep exact decimals and negative profit', () {
    final row = {
      'bucket': '2026-12',
      'orderCount': 2,
      'revenue': '0.10',
      'cogs': '0.30',
      'grossProfit': '-0.20',
      'ordersWithoutCost': 0,
    };
    final data = {
      'groupBy': 'month',
      'rows': [row, row],
    };
    final report = parseReport(data, ReportGroup.month);
    expect(report.orders, 4);
    expect(report.revenue, 20);
    expect(report.rows.first.bucket, '12/2026');
    expect(report.rows.first.profit, -20);
    row.remove('cogs');
    expect(() => parseReport(data, ReportGroup.month), throwsFormatException);
  });
}
