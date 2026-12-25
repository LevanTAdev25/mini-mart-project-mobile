import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/manager_home_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/dashboard/model/manager_home_summary.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/invoice/repository/invoice_repository.dart';
import 'package:mini_mart_flutter/features/sales_report/model/sales_report.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

typedef DashboardShift = ({int id, int? opening, int? expected});

typedef SevenDaysSalesResult = ({
  ManagerTodayMetrics today,
  List<RevenueBarPoint> bars,
});

class DashboardRepository {
  DashboardRepository(this._dio);

  final Dio _dio;

  Future<DashboardShift?> currentShift() async {
    final uri = _uri(StringValue.apiCurrentShiftPath);
    final response = await _dio.getUri<Object?>(uri);
    if (response.statusCode != 200) throw const FormatException();
    final data = response.data;
    if (data == null || data == StringValue.empty) return null;
    if (data is! Map || data['shiftId'] is! int) throw const FormatException();
    int? amount(Object? value) =>
        value == null ? null : ShiftCash.fromJson(value);
    return (
      id: data['shiftId'] as int,
      opening: amount(data['openingCash']),
      expected: amount(data['expectedCash']),
    );
  }

  static const _recentLimit = 3;
  late final _invoices = InvoiceRepository(_dio);

  Future<List<Invoice>> recentOrders(int shiftId) async {
    final page = await _invoices.history(1, shiftId: shiftId);
    return page.rows
        .where((order) => order.shiftId == shiftId)
        .take(_recentLimit)
        .toList(growable: false);
  }

  Future<Invoice> invoiceDetail(String id) => _invoices.detail(id);

  Future<SevenDaysSalesResult> fetchSevenDaysSales(DateTime now) async {
    final vn = now.toUtc().add(const Duration(hours: 7));
    final today = DateTime(vn.year, vn.month, vn.day);
    final start = today.subtract(const Duration(days: 6));
    final filter = (
      from: start,
      to: today,
      group: ReportGroup.day,
      shiftId: StringValue.empty,
    );
    final response = await _dio.get<Object?>(
      StringValue.apiSalesReportPath,
      queryParameters: filter.query,
    );
    final report = parseReport(response.data, ReportGroup.day);
    final byBucket = {for (final row in report.rows) row.bucket: row};
    final bars = _buildDayBars(start, today, byBucket);
    final todayRow = byBucket[reportDate(today)];
    final metrics = todayRow == null
        ? const ManagerTodayMetrics()
        : ManagerTodayMetrics(
            revenue: todayRow.revenue,
            orders: todayRow.orders,
            grossProfit: todayRow.profit,
          );
    return (today: metrics, bars: bars);
  }

  Future<List<RevenueBarPoint>> fetchSixMonthsSales(DateTime now) async {
    final vn = now.toUtc().add(const Duration(hours: 7));
    final start = DateTime(vn.year, vn.month - 5, 1);
    final end = DateTime(vn.year, vn.month + 1, 0);
    final filter = (
      from: start,
      to: end,
      group: ReportGroup.month,
      shiftId: StringValue.empty,
    );
    final response = await _dio.get<Object?>(
      StringValue.apiSalesReportPath,
      queryParameters: filter.query,
    );
    final report = parseReport(response.data, ReportGroup.month);
    final byBucket = {for (final row in report.rows) row.bucket: row};
    return _buildMonthBars(vn, byBucket);
  }

  List<RevenueBarPoint> _buildDayBars(
    DateTime start,
    DateTime today,
    Map<String, ReportRow> byBucket,
  ) {
    final points = <RevenueBarPoint>[];
    for (var i = 0; i < 7; i++) {
      final date = start.add(Duration(days: i));
      final bucket = reportDate(date);
      final short = bucket.substring(0, 5);
      final isToday = date == today;
      points.add(
        RevenueBarPoint(
          label: short,
          detailLabel: isToday
              ? '$short · ${ManagerHomeStrings.chartTodayTag}'
              : short,
          revenue: byBucket[bucket]?.revenue ?? 0,
        ),
      );
    }
    return points;
  }

  List<RevenueBarPoint> _buildMonthBars(
    DateTime vn,
    Map<String, ReportRow> byBucket,
  ) {
    final points = <RevenueBarPoint>[];
    for (var i = 5; i >= 0; i--) {
      final date = DateTime(vn.year, vn.month - i, 1);
      final mm = date.month.toString().padLeft(2, '0');
      final bucket = '$mm/${date.year}';
      points.add(
        RevenueBarPoint(
          label: 'T${date.month}',
          detailLabel: '${ManagerHomeStrings.chartMonthPrefix} $bucket',
          revenue: byBucket[bucket]?.revenue ?? 0,
        ),
      );
    }
    return points;
  }

  Future<List<PendingShift>> fetchPendingShifts() async {
    final response = await _dio.getUri<Object?>(
      _uri(StringValue.apiPendingShiftsPath),
    );
    if (response.statusCode != 200) throw const FormatException();
    final data = response.data;
    if (data is! List<Object?>) throw const FormatException();
    return data.map(PendingShift.fromJson).toList(growable: false);
  }

  Future<ExpiringAlert?> fetchExpiringAlert(DateTime now) async {
    final response = await _dio.get<Object?>(
      StockTab.batches.path,
      queryParameters: const {'page': 1, 'expiringInDays': 30},
    );
    final data = response.data;
    if (data is! Map || data['rows'] is! List) return null;
    final rows = data['rows'] as List;
    if (rows.isEmpty) return null;
    final vn = now.toUtc().add(const Duration(hours: 7));
    final today = DateTime.utc(vn.year, vn.month, vn.day);
    int? minDays;
    for (final item in rows) {
      if (item is! Map) continue;
      final expiry = DateTime.tryParse(item['expiryDate']?.toString() ?? '');
      if (expiry == null) continue;
      final days = DateTime.utc(
        expiry.year,
        expiry.month,
        expiry.day,
      ).difference(today).inDays;
      if (minDays == null || days < minDays) minDays = days;
    }
    return ExpiringAlert(count: rows.length, nearestDays: minDays);
  }

  Future<LowStockAlert?> fetchLowStockAlert() async {
    final response = await _dio.get<Object?>(StockTab.low.path);
    final data = response.data;
    if (data is! List || data.isEmpty) return null;
    final first = data.first;
    if (first is! Map) return null;
    return LowStockAlert(
      count: data.length,
      productName: first['name']?.toString() ?? StringValue.empty,
      qty: (first['available_base_qty'] as num?)?.toInt() ?? 0,
      unit: first['base_unit']?.toString() ?? StringValue.empty,
    );
  }

  Uri _uri(String path) => Uri.parse(_dio.options.baseUrl).resolve(path);
}
