import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

typedef VietQrPaymentData = ({
  String id,
  String code,
  int total,
  int bankAmount,
  String paymentCode,
  String url,
  DateTime expiresAt,
});

extension type VietQrPayment(VietQrPaymentData data) {
  static VietQrPayment parse(Object? json) {
    if (json case {
      'orderId': final String id,
      'orderCode': final String code,
      'total': final Object total,
      'bankAmount': final Object bank,
      'paymentCode': final String paymentCode,
      'qrUrl': final String url,
      'expiresAt': final String expiresAt,
    }) {
      final uri = Uri.parse(url);
      if (!RegExp(r'^[0-9]+$').hasMatch(id) ||
          uri.scheme != 'https' ||
          uri.host != StringValue.vietQrHost ||
          uri.userInfo.isNotEmpty ||
          paymentCode.isEmpty) {
        throw const FormatException();
      }
      return VietQrPayment((
        id: id,
        code: code,
        total: ShiftCash.fromJson(total),
        bankAmount: ShiftCash.fromJson(bank),
        paymentCode: paymentCode,
        url: url,
        expiresAt: DateTime.parse(expiresAt),
      ));
    }
    throw const FormatException();
  }

  int get bankAmount => data.bankAmount;
  int get total => data.total;

  Map<String, Object> toJson() => {
    'orderId': data.id,
    'orderCode': data.code,
    'total': ShiftCash.toJson(total),
    'bankAmount': ShiftCash.toJson(bankAmount),
    'paymentCode': data.paymentCode,
    'qrUrl': data.url,
    'expiresAt': data.expiresAt.toUtc().toIso8601String(),
  };
}
