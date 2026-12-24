import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

typedef InvoiceItem = ({
  String product,
  String unit,
  int qty,
  int price,
  int total,
});
typedef InvoicePayment = ({String method, int amount});
typedef InvoicePage = ({List<Invoice> rows, bool hasMore});

final class Invoice {
  Invoice._(Map<String, dynamic> data, bool detail)
    : id = _orderId(data['orderId']),
      code = data['orderCode'] as String,
      createdAt = DateTime.parse(data['createdAt'] as String).toUtc(),
      cashierId = data['cashierId'] as int,
      shiftId = data['shiftId'] as int,
      status = data['status'] as String,
      discountReason = data['discountReason'] as String?,
      refundMethod = data['refundMethod'] as String?,
      refundShiftId = data['refundShiftId'] as int?,
      refundedBy = data['refundedBy']?.toString(),
      refundedAt = DateTime.tryParse(data['refundedAt']?.toString() ?? ''),
      subtotal = ShiftCash.fromJson(data['subtotal']),
      discount = ShiftCash.fromJson(data['discountTotal']),
      total = ShiftCash.fromJson(data['total']),
      items = detail ? (data['items'] as List).map(_item).toList() : const [],
      payments = detail
          ? (data['payments'] as List).map(_payment).toList()
          : const [];

  factory Invoice.parse(Object? data, {String? expectedId}) {
    if (data is! Map<String, dynamic>) throw const FormatException();
    try {
      final order = Invoice._(data, expectedId != null);
      if (order.id.isEmpty || (expectedId != null && expectedId != order.id)) {
        throw const FormatException();
      }
      return order;
    } on TypeError {
      throw const FormatException();
    }
  }

  final String id, code, status;
  final String? discountReason, refundMethod, refundedBy;
  final int? refundShiftId;
  final DateTime? refundedAt;
  final DateTime createdAt;
  final int cashierId, shiftId, subtotal, discount, total;
  final List<InvoiceItem> items;
  final List<InvoicePayment> payments;

  static String _orderId(Object? value) {
    if (value is int || value is String) return value.toString();
    throw const FormatException();
  }

  static InvoiceItem _item(Object? value) {
    if (value case {
      'productName': final String name,
      'unitName': final String unit,
      'qty': final int qty,
      'unitPrice': final price,
      'lineTotal': final total,
    } when qty > 0) {
      return (
        product: name,
        unit: unit,
        qty: qty,
        price: ShiftCash.fromJson(price),
        total: ShiftCash.fromJson(total),
      );
    }
    throw const FormatException();
  }

  static InvoicePayment _payment(Object? value) {
    if (value case {'method': final String method, 'amount': final amount}) {
      return (method: method, amount: ShiftCash.fromJson(amount));
    }
    throw const FormatException();
  }
}
