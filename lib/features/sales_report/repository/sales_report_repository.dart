import 'dart:typed_data';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_history.dart';
import 'package:mini_mart_flutter/features/shift/repository/shift_repository.dart';
import '../model/sales_report.dart';

class SalesReportRepository {
  SalesReportRepository(this._dio);
  final Dio _dio;
  static const _top = '/api/reports/top-products';
  static const _valuation = '/api/reports/inventory-valuation';

  Future<int> valuation({bool includeInactive = false}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      _valuation,
      queryParameters: {'includeInactive': includeInactive},
    );
    return ShiftCash.fromJson(response.data?['grandTotalValue']);
  }

  /// Names and dates of recent shifts; the report still works without them.
  Future<Map<int, ShiftHistoryEntry>> shifts() async {
    try {
      final result = await ShiftRepository(_dio).history(page: 1);
      return {for (final entry in result.rows) entry.id: entry};
    } on Exception {
      return const {};
    }
  }

  Future<List<BestSeller>> top(ReportFilter filter, bool quantity) async {
    if (filter.shiftId.isNotEmpty || filter.validationError != null) {
      throw const FormatException();
    }
    final query = filter.query
      ..remove('groupBy')
      ..['sortBy'] = quantity ? 'qty' : 'revenue';
    final result = await _dio.get<Map<String, dynamic>>(
      _top,
      queryParameters: query,
    );
    return (result.data!['rows'] as List).map(parseBestSeller).toList();
  }

  Future<Uint8List> export(ReportFilter filter) async {
    if (filter.validationError != null) throw const FormatException();
    final response = await _dio.get<List<int>>(
      '${StringValue.apiSalesReportPath}/export',
      queryParameters: filter.query,
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes == null || bytes.length < 4 || bytes[0] != 80 || bytes[1] != 75) {
      throw const FormatException();
    }
    return Uint8List.fromList(bytes);
  }

  Future<SalesReport> load(ReportFilter filter) async {
    final response = await _dio.get<Object?>(
      StringValue.apiSalesReportPath,
      queryParameters: filter.query,
    );
    return parseReport(response.data, filter.group);
  }
}
