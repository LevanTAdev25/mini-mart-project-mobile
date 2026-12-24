import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/employee_account/model/create_employee_request.dart';

class EmployeeAccountRepository {
  EmployeeAccountRepository(this._dio);

  final Dio _dio;

  Future<({List<Employee> rows, bool more})> list(
    int page,
    String? role,
    bool? active,
  ) async {
    final response = await _dio.get<Map<String, dynamic>>(
      StringValue.apiCreateUserPath,
      queryParameters: {'page': page, 'role': ?role, 'isActive': ?active},
    );
    final data = response.data!;
    return (
      rows: (data['rows'] as List).map(parseEmployee).toList(),
      more: data['hasMore'] as bool,
    );
  }

  Future<void> update(
    Employee user,
    String name,
    String role,
    bool active,
  ) async {
    if (user.role == 'ADMIN' ||
        (user.role != role &&
            !EmployeeRole.values.any((r) => r.apiValue == role))) {
      throw const FormatException();
    }
    final changes = {
      if (name.trim() != user.name)
        'fullName': name.trim().isEmpty ? null : name.trim(),
      if (role != user.role) 'role': role,
      if (active != user.active) 'isActive': active,
    };
    if (changes.isEmpty) return;
    await _dio.patch<Object?>(
      '${StringValue.apiCreateUserPath}/${user.id}',
      data: changes,
    );
  }

  Future<void> reset(Employee user, String password) async {
    if (user.role == 'ADMIN') {
      throw const FormatException();
    }
    await _dio.patch<void>(
      '${StringValue.apiCreateUserPath}/${user.id}/reset-password',
      data: {'newPassword': password},
    );
  }

  Future<void> create(CreateEmployeeRequest request) async {
    final uri = Uri.parse(
      _dio.options.baseUrl,
    ).resolve(StringValue.apiCreateUserPath);
    final response = await _dio.postUri<Object?>(uri, data: request.toJson());
    if (response.statusCode != 201) throw const FormatException();
  }
}
