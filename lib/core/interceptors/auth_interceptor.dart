import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(
    this._apiUri,
    this._readAccessToken,
    this._allowAccessToken,
    this._onUnauthorized,
  );

  static const _authorizationHeader = 'Authorization';
  static const _bearerPrefix = 'Bearer ';

  final Uri _apiUri;
  final String? Function() _readAccessToken;
  final bool Function(String token) _allowAccessToken;
  final void Function(String token) _onUnauthorized;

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

    _authorize(options, handler, accessToken);
  }

  void _authorize(
    RequestOptions options,
    RequestInterceptorHandler handler,
    String? accessToken,
  ) {
    if (accessToken == null || accessToken.isEmpty) {
      handler.reject(
        DioException(
          requestOptions: options,
          message: StringValue.apiMissingAccessToken,
        ),
      );
      return;
    }

    if (!_allowAccessToken(accessToken)) {
      _onUnauthorized(accessToken);
      handler.reject(
        DioException(
          requestOptions: options,
          message: StringValue.sessionExpiredTitle,
        ),
      );
      return;
    }

    options.headers[_authorizationHeader] = '$_bearerPrefix$accessToken';
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final options = err.requestOptions;
    if (err.response?.statusCode == 401 && _requiresToken(options)) {
      final authorization = options.headers[_authorizationHeader];
      if (authorization is String && authorization.startsWith(_bearerPrefix)) {
        _onUnauthorized(authorization.substring(_bearerPrefix.length));
      }
    }
    handler.next(err);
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
