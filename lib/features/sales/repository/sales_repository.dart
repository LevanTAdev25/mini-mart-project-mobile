import 'package:dio/dio.dart';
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

  Future<Box<String>> _box() =>
      Hive.openBox<String>(StringValue.pendingSalesBox);
}
