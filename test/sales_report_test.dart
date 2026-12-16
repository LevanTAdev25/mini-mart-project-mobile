import 'package:flutter_test/flutter_test.dart';
import 'package:mini_mart_flutter/features/sales_report/model/sales_report.dart';

void main() {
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
