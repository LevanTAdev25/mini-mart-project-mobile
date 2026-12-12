import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._apiUri, this._readAccessToken);

  static const _authorizationHeader = 'Authorization';

  final Uri _apiUri;
  final String? Function() _readAccessToken;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!_requiresToken(options)) {
      handler.next(options);
      return;
    }

    final String? accessToken;
    try {
      accessToken = _readAccessToken()?.trim();
    } catch (error, stackTrace) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
          message: StringValue.apiUnauthorized,
        ),
      );
      return;
    }

    if (accessToken == null || accessToken.isEmpty) {
      handler.reject(
        DioException(
          requestOptions: options,
          message: StringValue.apiMissingAccessToken,
        ),
      );
      return;
    }

    options.headers[_authorizationHeader] = 'Bearer $accessToken';
    handler.next(options);
  }

  bool _requiresToken(RequestOptions options) {
    final uri = options.uri;
    if (uri.scheme != _apiUri.scheme ||
        uri.host != _apiUri.host ||
        uri.port != _apiUri.port) {
      return false;
    }

    final path = uri.path.endsWith('/')
        ? uri.path.substring(0, uri.path.length - 1)
        : uri.path;
    return options.method != 'POST' ||
        (path != StringValue.apiLoginPath &&
            path != StringValue.apiRefreshPath);
  }
}
