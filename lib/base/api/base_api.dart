import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/core/interceptors/auth_interceptor.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';

class BaseApi {
  final Dio dio;
  BaseApi._internal()
    : dio = Dio(
        BaseOptions(
          baseUrl: "http://localhost:3000",
          connectTimeout: Duration(seconds: 5),
          receiveTimeout: Duration(seconds: 5),
        ),
      ) {
    dio.interceptors.addAll([
      AuthInterceptor(
        Uri.parse(dio.options.baseUrl),
        () => Get.find<AuthService>().accessToken,
        (token) => Get.find<SessionGuard>().canUseAccessToken(token),
        (token) => Get.find<SessionGuard>().requestSignIn(token),
      ),
      InterceptorsWrapper(onError: BaseErrorResponse.handle),
    ]);
  }
  static BaseApi _instance = BaseApi._internal();
  factory BaseApi() => _instance;
}
