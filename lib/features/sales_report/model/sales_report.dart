import 'package:mini_mart_flutter/const/sales_report_strings.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

enum ReportGroup {
  day(ReportStrings.day),
  month(ReportStrings.month),
  shift(ReportStrings.shift);

  const ReportGroup(this.label);
  final String label;
}

typedef ReportFilter = ({
  DateTime? from,
  DateTime? to,
  ReportGroup group,
  String shiftId,
});

ReportFilter currentMonth(DateTime now) {
  final date = now.toUtc().add(const Duration(hours: 7));
  return (
    from: DateTime(date.year, date.month),
    to: DateTime(date.year, date.month + 1, 0),
    group: ReportGroup.day,
    shiftId: '',
  );
}

String _iso(DateTime date) => date.toIso8601String().split('T').first;
String reportDate(DateTime date) => _iso(date).split('-').reversed.join('/');

extension ReportQuery on ReportFilter {
  String? get validationError {
    if (shiftId.isNotEmpty &&
        (!RegExp(r'^\d+$').hasMatch(shiftId) ||
            (int.tryParse(shiftId) ?? 0) <= 0)) {
      return ReportStrings.invalidShift;
    }
    if (shiftId.isNotEmpty) {
      return from == null && to == null ? null : ReportStrings.mixed;
    }
    if (from == null || to == null) return ReportStrings.invalidDates;
    if (from!.isAfter(to!)) return ReportStrings.reversed;
    return null;
  }

  Map<String, String> get query => {
    'groupBy': group.name,
    if (from != null) 'from': _iso(from!),
    if (to != null) 'to': _iso(to!),
    if (shiftId.isNotEmpty) 'shiftId': int.parse(shiftId).toString(),
  };

  String get summary => ReportStrings.summary(
    [
      if (from != null && to != null)
        '${reportDate(from!)} - ${reportDate(to!)}',
      if (shiftId.isNotEmpty) '${ReportStrings.shift} $shiftId',
    ].join(' · '),
    group.label,
  );
}

int? _money(Object? value) => value == null ? null : ShiftCash.fromJson(value);
typedef BestSeller = ({String name, int qty, int revenue, int? grossRevenue});
BestSeller parseBestSeller(dynamic item) => (
  name: item['name'] as String,
  qty: item['totalBaseQty'] as int,
  revenue: ShiftCash.fromJson(item['netRevenue'] ?? item['revenue']),
  grossRevenue: _money(item['grossRevenue']),
);

typedef ReportRow = ({
  String bucket,
  int orders,
  int revenue,
  int? cost,
  int? profit,
  int missing,
  int? refundedCount,
  int? refundedTotal,
  int? inventoryLoss,
  int? netProfit,
});
typedef SalesReport = ({List<ReportRow> rows, int orders, int revenue});

SalesReport parseReport(Object? data, ReportGroup group) {
  if (data case {
    'groupBy': final String key,
    'rows': final List rows,
  } when key == group.name) {
    final items = rows.map((item) => _parseRow(item, group)).toList();
    return (
      rows: items,
      orders: items.fold<int>(0, (sum, row) => sum + row.orders),
      revenue: items.fold<int>(0, (sum, row) => sum + row.revenue),
    );
  }
  throw const FormatException();
}

ReportRow _parseRow(Object? item, ReportGroup group) {
  if (item case {
    'bucket': final Object bucket,
    'orderCount': final int orders,
    'revenue': final revenue,
    'cogs': final cost,
    'grossProfit': final profit,
    'ordersWithoutCost': final int missing,
  }) {
    if (orders < 0 || missing < 0 || missing > orders) {
      throw const FormatException();
    }
    if (missing > 0 && (cost != null || profit != null)) {
      throw const FormatException();
    }
    return (
      bucket: _bucket(bucket, group),
      orders: orders,
      revenue: ShiftCash.fromJson(revenue),
      cost: missing > 0 ? null : ShiftCash.fromJson(cost),
      profit: missing > 0 ? null : ShiftCash.fromJson(profit),
      missing: missing,
      refundedCount: item['refundedCount'] as int?,
      refundedTotal: _money(item['refundedTotal']),
      inventoryLoss: _money(item['inventoryLoss']),
      netProfit: _money(item['netProfitEstimate']),
    );
  }
  throw const FormatException();
}

String _bucket(Object value, ReportGroup group) {
  if (value is! String && value is! int) throw const FormatException();
  final raw = value.toString().trim();
  if (raw.isEmpty) throw const FormatException();
  if (group == ReportGroup.shift) return raw;
  final pattern = group == ReportGroup.day
      ? RegExp(r'^\d{4}-\d{2}-\d{2}$')
      : RegExp(r'^\d{4}-\d{2}$');
  return pattern.hasMatch(raw) ? raw.split('-').reversed.join('/') : raw;
}

String reportMoney(int amount) => ReportStrings.money(ShiftCash.format(amount));
