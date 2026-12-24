import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/login/model/login_request.dart';
import 'package:mini_mart_flutter/features/login/model/login_response.dart';

class LoginRepository {
  LoginRepository(this._dio);

  final Dio _dio;

  Future<bool> healthy() async {
    final response = await _dio.get<Map<String, dynamic>>(
      StringValue.apiHealth,
    );
    return response.data?['status'] == 'ok';
  }

  Future<Map<String, dynamic>> profile() async {
    final response = await _dio.get<Map<String, dynamic>>(StringValue.apiMe);
    return response.data!;
  }

  Future<Object?> changePassword(String current, String next) async {
    final response = await _dio.post<Object?>(
      StringValue.apiChangePassword,
      data: {'currentPassword': current, 'newPassword': next},
    );
    if (response.statusCode != 200) throw const FormatException();
    return response.data;
  }

  Future<LoginResponse> login(LoginModel credentials) async {
    final uri = Uri.parse(
      _dio.options.baseUrl,
    ).resolve(StringValue.apiLoginPath);
    final response = await _dio.postUri<Object?>(
      uri,
      data: credentials.toJson(),
    );
    final data = response.data;
    if (response.statusCode != 200 || data is! Map<String, dynamic>) {
      throw const FormatException();
    }
    if (data
        case {
          'accessToken': final String access,
          'refreshToken': final String refresh,
          'user': {'id': int(), 'role': final String role},
        }
        when access.trim().isNotEmpty &&
            refresh.trim().isNotEmpty &&
            role.trim().isNotEmpty) {
      return LoginResponse.fromJson(data);
    }
    throw const FormatException();
  }
}
