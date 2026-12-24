import 'package:mini_mart_flutter/const/sales_report_strings.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_history.dart';
import 'sales_report.dart';

/// One column of the comparison chart and the figures shown when it is chosen.
typedef ReportPoint = ({
  String label,
  String title,
  String caption,
  ReportRow row,
});

typedef StockValue = ({int active, int all, DateTime at});

const _dayCount = 7, _monthCount = 6, _shiftCount = 5, _shiftDays = 30;

DateTime vietnamNow([DateTime? now]) =>
    (now ?? DateTime.now()).toUtc().add(const Duration(hours: 7));

DateTime vietnamToday() {
  final now = vietnamNow();
  return DateTime(now.year, now.month, now.day);
}

/// Date range covered by the chart that ends at [end].
ReportFilter reportWindow(ReportGroup group, DateTime end) {
  final from = switch (group) {
    ReportGroup.day => DateTime(end.year, end.month, end.day - _dayCount + 1),
    ReportGroup.month => DateTime(end.year, end.month - _monthCount + 1),
    ReportGroup.shift => DateTime(
      end.year,
      end.month,
      end.day - _shiftDays + 1,
    ),
  };
  final to = group == ReportGroup.month
      ? DateTime(end.year, end.month + 1, 0)
      : end;
  return (from: from, to: to, group: group, shiftId: '');
}

String _two(int value) => value.toString().padLeft(2, '0');

String reportClock(DateTime time) => '${_two(time.hour)}:${_two(time.minute)}';

ReportRow _emptyRow(String bucket) => (
  bucket: bucket,
  orders: 0,
  revenue: 0,
  cost: 0,
  profit: 0,
  missing: 0,
  refundedCount: 0,
  refundedTotal: 0,
  inventoryLoss: 0,
  netProfit: 0,
);

List<ReportPoint> dayPoints(SalesReport report, DateTime end) {
  final rows = {for (final row in report.rows) row.bucket: row};
  final caption = end == vietnamToday()
      ? ReportStrings.lastDays
      : ReportStrings.daysTo(reportDate(end).substring(0, 5));
  return [
    for (var i = _dayCount - 1; i >= 0; i--)
      _dayPoint(DateTime(end.year, end.month, end.day - i), rows, caption),
  ];
}

ReportPoint _dayPoint(
  DateTime date,
  Map<String, ReportRow> rows,
  String caption,
) {
  final bucket = reportDate(date);
  return (
    label: bucket.substring(0, 5),
    title: bucket,
    caption: caption,
    row: rows[bucket] ?? _emptyRow(bucket),
  );
}

List<ReportPoint> monthPoints(SalesReport report, DateTime end) {
  final rows = {for (final row in report.rows) row.bucket: row};
  final today = vietnamToday();
  final current = end.year == today.year && end.month == today.month;
  final caption = current
      ? ReportStrings.lastMonths
      : ReportStrings.monthsTo('${end.month}/${end.year}');
  return [
    for (var i = _monthCount - 1; i >= 0; i--)
      _monthPoint(DateTime(end.year, end.month - i), rows, caption),
  ];
}

ReportPoint _monthPoint(
  DateTime date,
  Map<String, ReportRow> rows,
  String caption,
) {
  final bucket = '${_two(date.month)}/${date.year}';
  return (
    label: ReportStrings.monthShort(date.month),
    title: ReportStrings.monthTitle('${date.month}/${date.year}'),
    caption: caption,
    row: rows[bucket] ?? _emptyRow(bucket),
  );
}

/// The latest shifts, named from the shift history when it is available.
List<ReportPoint> shiftPoints(
  SalesReport report,
  Map<int, ShiftHistoryEntry> shifts,
) {
  int id(ReportRow row) => int.tryParse(row.bucket) ?? 0;
  final rows = [...report.rows]..sort((a, b) => id(a).compareTo(id(b)));
  final skip = rows.length > _shiftCount ? rows.length - _shiftCount : 0;
  return [for (final row in rows.skip(skip)) _shiftPoint(row, shifts)];
}

ReportPoint _shiftPoint(ReportRow row, Map<int, ShiftHistoryEntry> shifts) {
  final entry = shifts[int.tryParse(row.bucket)];
  final code = row.bucket.padLeft(2, '0');
  final opened = entry == null ? null : vietnamNow(entry.openedAt);
  return (
    label: '#$code',
    title: ReportStrings.shiftTitle(
      code,
      opened == null ? null : reportDate(opened).substring(0, 5),
    ),
    caption: entry?.cashier ?? ReportStrings.recentShift,
    row: row,
  );
}
