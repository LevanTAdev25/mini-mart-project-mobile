import 'package:dio/dio.dart';

class BaseApi {
  final Dio dio;
  BaseApi._internal()
    : dio = Dio(
        BaseOptions(
          baseUrl: "https://minimart-api-staging.onrender.com/api",
          connectTimeout: Duration(seconds: 5),
          receiveTimeout: Duration(seconds: 5),
        ),
      );
  static BaseApi _instance = BaseApi._internal();
  factory BaseApi() => _instance;
}
