import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/dashboard/model/manager_home_summary.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/sales_report/model/sales_report.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';

class DashboardRepository {
  DashboardRepository(this._dio);

  final Dio _dio;

  Future<bool> hasOpenShift() async {
    final uri = _uri(StringValue.apiCurrentShiftPath);
    final response = await _dio.getUri<Object?>(uri);
    if (response.statusCode != 200) throw const FormatException();
    final data = response.data;
    if (data == null || data == StringValue.empty) return false;
    if (data case {'shiftId': int()}) return true;
    throw const FormatException();
  }

  Future<ManagerTodayMetrics> fetchTodayMetrics(DateTime now) async {
    final vn = now.toUtc().add(const Duration(hours: 7));
    final today = DateTime(vn.year, vn.month, vn.day);
    final filter = (
      from: today,
      to: today,
      group: ReportGroup.day,
      shiftId: StringValue.empty,
    );
    final response = await _dio.get<Object?>(
      StringValue.apiSalesReportPath,
      queryParameters: filter.query,
    );
    final report = parseReport(response.data, ReportGroup.day);
    final hasMissing = report.rows.any((row) => row.profit == null);
    final profit = hasMissing
        ? null
        : report.rows.fold<int>(0, (sum, row) => sum + (row.profit ?? 0));
    return ManagerTodayMetrics(
      revenue: report.revenue,
      orders: report.orders,
      grossProfit: profit,
    );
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
