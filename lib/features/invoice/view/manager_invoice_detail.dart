import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/manager_invoice_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/features/invoice/invoice_pdf.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/invoice/view/invoice_bottom_sheet.dart';
import 'package:mini_mart_flutter/features/invoice/view/manager_refund_page.dart';
import 'package:mini_mart_flutter/features/invoice/view/manager_refund_result_page.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart'
    show saleMoney;

/// Invoice detail shown to the roles that can supervise.
Widget managerInvoiceContent(
  BuildContext context,
  InvoiceController controller,
  Invoice order, {
  bool sheet = false,
}) {
  final busy = controller.isLoadingOverlay.value;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: BaseSpacing.space12,
    children: [
      if (sheet)
        const Text(InvoiceStrings.detail, style: BaseTextStyles.screenTitle),
      _invoiceCard(order),
      if (order.status == 'REFUNDED') _refundCard(order),
      if (controller.refundable)
        ManagerDangerButton(
          label: InvoiceStrings.refund,
          onPressed: busy ? null : () => _refund(context, controller, order),
        ),
      if (InvoicePdf.supported)
        ManagerSecondaryButton(
          label: InvoiceStrings.save,
          onPressed: busy
              ? null
              : () => saveInvoicePdf(context, controller, order),
        ),
      if (sheet)
        ManagerSecondaryButton(
          muted: true,
          label: StringValue.accountClose,
          onPressed: busy ? null : () => Navigator.pop(context),
        ),
    ],
  );
}

const _divider = Divider(height: 25, color: BaseColor.tetGoldBorder);

Widget _invoiceCard(Invoice order) => ManagerProductCard(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: BaseSpacing.space8,
    children: [
      _heading(order),
      Text(
        '${InvoiceStrings.time(order.createdAt)} · ${InvoiceStrings.staff(order.cashierId, order.shiftId)}',
        style: BaseTextStyles.caption,
      ),
      _divider,
      const Text(
        ManagerInvoiceStrings.soldItems,
        style: BaseTextStyles.sectionTitle,
      ),
      for (final item in order.items) _item(item),
      ManagerInfoRow(InvoiceStrings.subtotal, saleMoney(order.subtotal)),
      ManagerInfoRow(InvoiceStrings.discount, saleMoney(order.discount)),
      _divider,
      const Text(
        ManagerInvoiceStrings.originalPayment,
        style: BaseTextStyles.sectionTitle,
      ),
      for (final payment in order.payments)
        ManagerInfoRow(
          InvoiceStrings.method(payment.method),
          saleMoney(payment.amount),
        ),
      _divider,
      ManagerInfoRow(
        ManagerInvoiceStrings.grandTotal,
        saleMoney(order.total),
        emphasized: true,
      ),
    ],
  ),
);

Widget _heading(Invoice order) => Row(
  spacing: BaseSpacing.space8,
  children: [
    Expanded(child: Text(order.code, style: BaseTextStyles.sectionTitle)),
    Flexible(
      child: ManagerStatusBadge(
        InvoiceStrings.status(order.status),
        tone: order.status == 'COMPLETED'
            ? ManagerTone.success
            : ManagerTone.warning,
      ),
    ),
  ],
);

Widget _item(InvoiceItem item) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Row(
      spacing: BaseSpacing.space8,
      children: [
        Expanded(child: Text(item.product, style: BaseTextStyles.body)),
        Text(saleMoney(item.total), style: BaseTextStyles.itemTitle),
      ],
    ),
    Text(InvoiceStrings.quantity(item), style: BaseTextStyles.caption),
  ],
);

Widget _refundCard(Invoice order) => ManagerProductCard(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: BaseSpacing.space8,
    children: [
      const Text(
        ManagerInvoiceStrings.refundInfo,
        style: BaseTextStyles.sectionTitle,
      ),
      ManagerInfoRow(InvoiceStrings.refundTotal, saleMoney(order.total)),
      if (order.refundMethod case final method?)
        ManagerInfoRow(
          InvoiceStrings.refundMethod,
          InvoiceStrings.method(method),
        ),
      if (order.refundShiftId case final shift?)
        ManagerInfoRow(InvoiceStrings.refundShift, '#$shift'),
      if (order.refundedBy case final user?)
        ManagerInfoRow(InvoiceStrings.refundedBy, '#$user'),
      if (order.refundedAt case final at?)
        ManagerInfoRow(InvoiceStrings.refundedAt, InvoiceStrings.time(at)),
    ],
  ),
);

Future<void> _refund(
  BuildContext context,
  InvoiceController controller,
  Invoice order,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final request = await showManagerRefundPage(
    context,
    order,
    canRefundCash: controller.canRefundCash,
    loadShift: controller.canRefundCash
        ? controller.repository.currentShiftId
        : null,
  );
  if (request == null || !context.mounted) return;
  final message = await controller.refund(
    order,
    request.note,
    cash: request.cash,
  );
  if (message == InvoiceStrings.refunded && navigator.mounted) {
    await showRefundResult(navigator, order, request);
    return;
  }
  if (message != null && messenger.mounted) {
    BaseSnackBar.showWith(messenger, message);
  }
}
