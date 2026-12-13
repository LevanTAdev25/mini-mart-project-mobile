import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';

class DashboardRepository {
  DashboardRepository(this._dio);

  final Dio _dio;

  Future<bool> hasOpenShift() async {
    final uri = Uri.parse(
      _dio.options.baseUrl,
    ).resolve(StringValue.apiCurrentShiftPath);
    final response = await _dio.getUri<Object?>(uri);
    if (response.statusCode != 200) throw const FormatException();

    final data = response.data;
    if (data == null || data == StringValue.empty) return false;
    if (data case {'shiftId': int()}) return true;
    throw const FormatException();
  }
}
