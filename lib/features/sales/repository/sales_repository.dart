import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/features/sales/model/vietqr_payment.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/sales/model/sale.dart';

class SalesRepository {
  const SalesRepository(this._dio);

  final Dio _dio;

  Future<SaleAttempt?> pending(int accountId) async {
    final value = (await _box()).get(accountId);
    return value == null ? null : SaleAttempt.decode(value);
  }

  Future<void> save(int accountId, SaleAttempt attempt) async =>
      (await _box()).put(accountId, attempt.encode());

  Future<void> clear(int accountId) async => (await _box()).delete(accountId);

  Future<SaleReceipt> checkout(SaleAttempt attempt) async {
    final uri = Uri.parse(
      _dio.options.baseUrl,
    ).resolve(StringValue.apiCheckoutPath);
    final response = await _dio.postUri<Object?>(
      uri,
      data: attempt.payload,
      options: Options(headers: {StringValue.idempotencyHeader: attempt.key}),
    );
    if (response.statusCode != 201) throw const FormatException();
    return SaleReceipt.fromJson(response.data);
  }

  Uri _qrUri([String suffix = '']) => Uri.parse(
    _dio.options.baseUrl,
  ).resolve('${StringValue.apiVietQrPath}$suffix');

  Future<VietQrPayment> createQr(SaleAttempt attempt) async {
    final response = await _dio.postUri<Object?>(
      _qrUri(),
      data: attempt.payload,
      options: Options(headers: {StringValue.idempotencyHeader: attempt.key}),
    );
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw const FormatException();
    }
    final qr = VietQrPayment.parse(response.data);
    final bank = attempt.payments.singleWhere((p) => p.$1 == 'BANK').$2;
    if (qr.total != attempt.total || qr.bankAmount != bank) {
      throw const FormatException();
    }
    return qr;
  }

  Future<String> qrStatus(String id, {bool cancel = false}) async {
    final uri = _qrUri('/$id/${cancel ? 'cancel' : 'status'}');
    final response = cancel
        ? await _dio.postUri<Object?>(uri, data: {})
        : await _dio.getUri<Object?>(uri);
    if (response.data case {
      'orderId': final String actual,
      'status': final String status,
    } when actual == id) {
      return switch (status) {
        'PAID' || 'COMPLETED' => 'COMPLETED',
        'PENDING_PAYMENT' || 'CANCELLED' => status,
        _ => throw const FormatException(),
      };
    }
    throw const FormatException();
  }

  Future<Box<String>> _box() =>
      Hive.openBox<String>(StringValue.pendingSalesBox);
}
