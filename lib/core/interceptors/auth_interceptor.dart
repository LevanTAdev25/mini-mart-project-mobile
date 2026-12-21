import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._dio) : _apiUri = Uri.parse(_dio.options.baseUrl);
  final Dio _dio;
  final Uri _apiUri;
  static const _retry = 'authRetried';
  static const _generation = 'sessionGeneration';
  static const _header = 'Authorization';
  AuthService get _auth => Get.find<AuthService>();
  SessionGuard get _guard => Get.find<SessionGuard>();

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_protected(options)) return handler.next(options);
    try {
      final generation = options.extra[_generation] ??= _auth.generation;
      final token = _auth.accessToken;
      if (token == null ||
          generation != _auth.generation ||
          _guard.isExpiring(token)) {
        throw const FormatException();
      }
      if (!_auth.isAccessTokenValid(token)) {
        if (options.extra[_retry] == true) throw const FormatException();
        await _guard.refreshOrSignIn(_dio, token);
        options.extra[_retry] = true;
      }
      final current = _auth.accessToken;
      if (current == null || generation != _auth.generation) {
        throw const FormatException();
      }
      options.headers[_header] = 'Bearer $current';
      handler.next(options);
    } on DioException catch (error) {
      handler.reject(error);
    } catch (error) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          message: StringValue.apiUnauthorized,
        ),
      );
    }
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    // A wrong current password also returns 401. Never replay this operation.
    if (options.uri.path == StringValue.apiChangePassword ||
        err.response?.statusCode != 401 ||
        !_protected(options) ||
        options.extra[_generation] != _auth.generation) {
      return handler.next(err);
    }
    final token = _auth.accessToken;
    if (token == null || _guard.isExpiring(token)) return handler.next(err);
    final current = options.headers[_header] == 'Bearer $token';
    if (options.extra[_retry] == true || !_auth.canRefresh) {
      if (current) _guard.requestSignIn(token);
      return handler.next(err);
    }
    try {
      if (current) await _guard.refreshOrSignIn(_dio, token);
      options.extra[_retry] = true;
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (error) {
      handler.reject(error);
    } catch (_) {
      handler.next(err);
    }
  }

  bool _protected(RequestOptions options) {
    final uri = options.uri;
    if (uri.scheme != _apiUri.scheme ||
        uri.host != _apiUri.host ||
        uri.port != _apiUri.port) {
      return false;
    }
    final path = uri.path.replaceFirst(RegExp(r'/$'), '');
    if (path == StringValue.apiHealth && options.method == 'GET') return false;
    return options.method != 'POST' ||
        !const {
          StringValue.apiLoginPath,
          StringValue.apiRefreshPath,
          StringValue.apiLogoutPath,
        }.contains(path);
  }
}
