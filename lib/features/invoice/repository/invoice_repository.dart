import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/features/shift/repository/shift_repository.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';

class InvoiceRepository {
  const InvoiceRepository(this._dio);
  final Dio _dio;
  Uri get _orders =>
      Uri.parse(_dio.options.baseUrl).resolve(StringValue.apiOrdersPath);

  Future<InvoicePage> history(
    int page, {
    DateTime? from,
    DateTime? to,
    int? shiftId,
    String? status,
  }) async {
    final data = await _get(
      _orders.replace(
        queryParameters: {
          'page': page.toString(),
          'pageSize': '20',
          if (shiftId != null) 'shiftId': shiftId.toString(),
          if (status case final String filter) 'status': filter,
          if (from != null) 'from': from.toIso8601String().split('T').first,
          if (to != null) 'to': to.toIso8601String().split('T').first,
        },
      ),
    );
    if (data case {
      'rows': final List<Object?> rows,
      'page': final int current,
      'pageSize': final int size,
      'hasMore': final bool more,
    } when current == page && size > 0 && size <= 100) {
      return (rows: rows.map(Invoice.parse).toList(), hasMore: more);
    }
    throw const FormatException();
  }

  Future<int?> currentShiftId() async =>
      (await ShiftRepository(_dio).current())?.id;

  Future<void> refund(String id, String note, {int? cashShift}) async {
    if (note.trim().length < 3 || (cashShift != null && cashShift <= 0)) {
      throw const FormatException();
    }
    if (!RegExp(r'^[0-9]+$').hasMatch(id)) {
      throw const FormatException();
    }
    final response = await _dio.postUri<Object?>(
      _orders.replace(pathSegments: [..._orders.pathSegments, id, 'return']),
      data: {
        'note': note.trim(),
        'refundMethod': cashShift == null ? 'BANK' : 'CASH',
        'refundShiftId': ?cashShift,
      },
    );
    if (response.data case {
      'orderId': final Object returned,
      'status': 'REFUNDED',
    } when returned.toString() == id) {
      return;
    }
    throw const FormatException();
  }

  Future<Invoice> detail(String id) async {
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(id)) {
      throw const FormatException();
    }
    final data = await _get(
      _orders.replace(pathSegments: [..._orders.pathSegments, id]),
    );
    return Invoice.parse(data, expectedId: id);
  }

  Future<Object?> _get(Uri uri) async {
    final response = await _dio.getUri<Object?>(uri);
    if (response.statusCode != 200) throw const FormatException();
    return response.data;
  }
}
