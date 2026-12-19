import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';

abstract final class InvoicePdf {
  static const channel = MethodChannel('mini_mart/invoice_pdf');
  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<bool> save(Invoice order) async {
    final lines = [
      '${StringValue.splashTitle}  ·  ${InvoiceStrings.detail}',
      '${order.code}  ·  ${InvoiceStrings.status(order.status)}',
      InvoiceStrings.time(order.createdAt),
      InvoiceStrings.staff(order.cashierId, order.shiftId),
      '',
      for (final item in order.items) ...[
        item.product,
        '    ${InvoiceStrings.quantity(item)}   =   ${saleMoney(item.total)}',
      ],
      '',
      '${InvoiceStrings.subtotal}    ${saleMoney(order.subtotal)}',
      '${InvoiceStrings.discount}    ${saleMoney(order.discount)}',
      '${SalesStrings.total}    ${saleMoney(order.total)}',
      '',
      SalesStrings.payment,
      for (final p in order.payments)
        '${InvoiceStrings.method(p.method)}    ${saleMoney(p.amount)}',
    ];
    return await channel.invokeMethod<bool>('save', {
          'name': 'MiniMart-${order.id}.pdf',
          'text': lines.join('\n'),
        }) ??
        false;
  }
}
