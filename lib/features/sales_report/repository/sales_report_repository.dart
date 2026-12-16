import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import '../model/sales_report.dart';

class SalesReportRepository {
  SalesReportRepository(this._dio);
  final Dio _dio;
  Future<SalesReport> load(ReportFilter filter) async {
    final response = await _dio.get<Object?>(
      StringValue.apiSalesReportPath,
      queryParameters: filter.query,
    );
    return parseReport(response.data, filter.group);
  }
}
