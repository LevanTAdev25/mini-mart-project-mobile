import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/core/interceptors/auth_interceptor.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';

class BaseApi {
  final Dio dio;
  BaseApi._internal()
    : dio = Dio(
        BaseOptions(
          baseUrl: "http://192.168.1.143:3000",
          connectTimeout: Duration(seconds: 5),
          receiveTimeout: Duration(seconds: 5),
        ),
      ) {
    dio.interceptors.addAll([
      AuthInterceptor(
        Uri.parse(dio.options.baseUrl),
        () => Get.find<AuthService>().getToken()?.accessToken,
      ),
      InterceptorsWrapper(onError: BaseErrorResponse.handle),
    ]);
  }
  static BaseApi _instance = BaseApi._internal();
  factory BaseApi() => _instance;
}
