import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';

class BaseErrorResponse extends DioException {
  BaseErrorResponse({required super.requestOptions}) : serverMessage = null;

  BaseErrorResponse._fromDio(
    DioException source, {
    required String message,
    this.serverMessage,
  }) : super(
         requestOptions: source.requestOptions,
         response: source.response,
         type: source.type,
         error: source.error,
         stackTrace: source.stackTrace,
         message: message,
       );

  final String? serverMessage;

  int? get statusCode => response?.statusCode;

  static void handle(DioException error, ErrorInterceptorHandler handler) {
    final response = error.response;
    final statusCode = response?.statusCode;
    if (statusCode == null || statusCode < 400 || statusCode >= 600) {
      handler.next(error);
      return;
    }

    handler.next(
      BaseErrorResponse._fromDio(
        error,
        message: _messageFor(statusCode),
        serverMessage: statusCode < 500
            ? _readServerMessage(response?.data)
            : null,
      ),
    );
  }

  static String _messageFor(int statusCode) {
    return switch (statusCode) {
      400 => StringValue.apiBadRequest,
      401 => StringValue.apiUnauthorized,
      403 => StringValue.apiForbidden,
      404 => StringValue.apiNotFound,
      409 => StringValue.apiConflict,
      429 => StringValue.apiRateLimit,
      >= 500 => StringValue.apiServerError,
      _ => StringValue.apiClientError,
    };
  }

  static String? _readServerMessage(Object? data) {
    if (data case {'message': final String message}) {
      final trimmedMessage = message.trim();
      return trimmedMessage.isEmpty ? null : trimmedMessage;
    }
    return null;
  }
}
