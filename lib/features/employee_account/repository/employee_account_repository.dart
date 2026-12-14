import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/employee_account/model/create_employee_request.dart';

class EmployeeAccountRepository {
  EmployeeAccountRepository(this._dio);

  final Dio _dio;

  Future<void> create(CreateEmployeeRequest request) async {
    final uri = Uri.parse(
      _dio.options.baseUrl,
    ).resolve(StringValue.apiCreateUserPath);
    final response = await _dio.postUri<Object?>(uri, data: request.toJson());
    if (response.statusCode != 201) throw const FormatException();
  }
}
