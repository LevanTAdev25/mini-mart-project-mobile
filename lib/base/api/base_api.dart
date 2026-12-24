import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/core/interceptors/auth_interceptor.dart';

class BaseApi {
  final Dio dio;
  BaseApi._internal()
    : dio = Dio(
        BaseOptions(
          baseUrl: "https://minimart-api-staging.onrender.com",
          connectTimeout: Duration(seconds: 5),
          receiveTimeout: Duration(seconds: 5),
        ),
      ) {
    dio.interceptors.addAll([
      AuthInterceptor(dio),
      InterceptorsWrapper(onError: BaseErrorResponse.handle),
    ]);
  }
  static final BaseApi _instance = BaseApi._internal();
  factory BaseApi() => _instance;
}
