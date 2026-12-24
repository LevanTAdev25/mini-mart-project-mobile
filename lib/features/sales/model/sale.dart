import 'dart:convert';
import 'dart:math';
import 'package:mini_mart_flutter/features/sales/model/vietqr_payment.dart';

import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

enum SalePayment { cash, bank, split, vietQr }

class SaleLine {
  const SaleLine(this.product, this.unit, this.quantity);

  final Product product;
  final ProductUnit unit;
  final int quantity;

  int get unitPrice => ShiftCash.fromJson(unit.price);
  int get total => unitPrice * quantity;
  Map<String, int> toJson() => {'unit_id': unit.id, 'qty': quantity};
}

class SaleAttempt {
  const SaleAttempt(this.key, this.payload, {this.useQr = false, this.qr});
  final bool useQr;
  final VietQrPayment? qr;
  SaleAttempt withQr(VietQrPayment payment) =>
      SaleAttempt(key, payload, useQr: true, qr: payment);

  factory SaleAttempt.create(
    int shiftId,
    Iterable<SaleLine> lines,
    List<Map<String, Object>> payments, {
    int discount = 0,
    String reason = '',
    bool useQr = false,
  }) => SaleAttempt(_newKey(), {
    'shiftId': shiftId,
    'items': lines.map((line) => line.toJson()).toList(growable: false),
    'payments': payments,
    if (discount > 0) 'discountReason': reason.trim(),
    if (discount > 0) 'discountAmount': ShiftCash.toJson(discount),
  }, useQr: useQr);

  factory SaleAttempt.decode(String value) {
    final data = jsonDecode(value);
    if (data case {
      'key': final String key,
      'payload': final Map<String, Object?> payload,
    }) {
      return SaleAttempt(
        key,
        payload,
        useQr: data['useQr'] == true,
        qr: data['qr'] == null ? null : VietQrPayment.parse(data['qr']),
      );
    }
    throw const FormatException();
  }

  final String key;
  final Map<String, Object?> payload;

  List<(String, int)> get payments => [
    for (final payment in payload['payments'] as List<Object?>)
      _paymentFromJson(payment),
  ];

  int get discount => ShiftCash.fromJson(payload['discountAmount'] ?? 0);
  int get total => payments.fold(0, (sum, payment) => sum + payment.$2);

  static (String, int) _paymentFromJson(Object? payment) {
    if (payment case {
      'method': final String method,
      'amount': final num amount,
    }) {
      return (method, ShiftCash.fromJson(amount));
    }
    throw const FormatException();
  }

  String encode() => jsonEncode({
    'key': key,
    'payload': payload,
    'useQr': useQr,
    'qr': qr?.toJson(),
  });

  static String _newKey() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

class SaleReceipt {
  const SaleReceipt(this.id, this.code, this.total);

  factory SaleReceipt.fromJson(Object? value) {
    if (value case {
      'orderId': final Object id,
      'orderCode': final String code,
      'total': final Object total,
    }) {
      if (id is! int && id is! String) throw const FormatException();
      return SaleReceipt(id.toString(), code, ShiftCash.fromJson(total));
    }
    throw const FormatException();
  }

  final String id;
  final String code;
  final int total;
}
