import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/base/widget/base_bottom_sheet.dart';
import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/features/invoice/invoice_pdf.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/invoice/repository/invoice_repository.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';

Future<void> showInvoiceSheet(
  BuildContext context,
  String id,
) => showBaseBottomSheet(
  context,
  (context) => GetBuilder<InvoiceController>(
    global: false,
    // Only dispose the sheet instance. The route owns the history controller.
    autoRemove: false,
    dispose: (state) => state.controller?.onDelete(),
    init: InvoiceController(
      InvoiceRepository(BaseApi().dio),
      orderId: id,
      canRefund:
          Get.isRegistered<AuthService>() &&
          DashboardAccess.fromRole(
            Get.find<AuthService>().getToken()?.user?.role,
          ).canSupervise,
    ),
    builder: (controller) => Obx(
      () => PopScope(
        canPop: !controller.isLoadingOverlay.value,
        child: invoiceContent(context, controller, sheet: true),
      ),
    ),
  ),
  dismissible: true,
);

Widget invoiceContent(
  BuildContext context,
  InvoiceController controller, {
  bool sheet = false,
}) {
  if (controller.isShowLoading.value) {
    return const LinearProgressIndicator(color: BaseColor.pos);
  }
  final order = controller.detail.value;
  if (order == null) {
    return BaseNotice(
      controller.error.value ?? InvoiceStrings.error,
      retry: controller.retry,
    );
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      if (sheet) Text(InvoiceStrings.detail, style: posBold(18)),
      _invoiceSummary(order),
      Text(CashierStrings.soldItems, style: posBold(14)),
      _items(order),
      _payment(order),
      ..._invoiceActions(context, controller, order),
      if (sheet)
        saleAction(
          StringValue.accountClose,
          controller.isLoadingOverlay.value
              ? null
              : () => Navigator.pop(context),
        ),
    ],
  );
}

List<Widget> _invoiceActions(
  BuildContext context,
  InvoiceController controller,
  Invoice order,
) => [
  if (controller.refundable)
    saleAction(
      InvoiceStrings.refund,
      controller.isLoadingOverlay.value
          ? null
          : () => _confirm(context, controller, order),
      secondary: true,
    ),
  if (!controller.canRefund && order.status == 'COMPLETED')
    Text(
      CashierStrings.returnHelp,
      style: posText(12, color: BaseColor.posMuted),
    ),
  if (InvoicePdf.supported)
    saleAction(
      InvoiceStrings.save,
      controller.isLoadingOverlay.value
          ? null
          : () => saveInvoicePdf(context, controller, order),
      secondary: true,
    ),
];

Widget _invoiceSummary(Invoice order) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  spacing: 6,
  children: [
    Row(
      spacing: 8,
      children: [
        Expanded(child: Text(order.code, style: posBold(15))),
        Flexible(
          child: BaseBadge(
            InvoiceStrings.status(order.status),
            color: order.status == 'COMPLETED'
                ? BaseColor.posMint
                : BaseColor.notice,
          ),
        ),
      ],
    ),
    Text(
      '${InvoiceStrings.time(order.createdAt)} · ${InvoiceStrings.staff(order.cashierId, order.shiftId)}',
      style: posText(12, color: BaseColor.posMuted),
    ),
  ],
);

Widget _items(Invoice order) => salePanel(
  Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      for (final item in order.items) ...[
        saleRow(item.product, saleMoney(item.total), strong: true),
        Text(
          InvoiceStrings.quantity(item),
          style: posText(12, color: BaseColor.posMuted),
        ),
        const Divider(color: BaseColor.posLine),
      ],
      saleRow(InvoiceStrings.subtotal, saleMoney(order.subtotal)),
      saleRow(InvoiceStrings.discount, saleMoney(order.discount)),
    ],
  ),
);

Widget _payment(Invoice order) => Column(
  spacing: 8,
  children: [
    saleRow(
      order.status == 'REFUNDED'
          ? InvoiceStrings.refundTotal
          : SalesStrings.total,
      saleMoney(order.total),
      strong: true,
    ),
    for (final p in order.payments)
      saleRow(InvoiceStrings.method(p.method), saleMoney(p.amount)),
  ],
);

Future<void> _confirm(
  BuildContext context,
  InvoiceController controller,
  Invoice order,
) async {
  final messenger = ScaffoldMessenger.of(context);
  var note = '';
  var cash = false;
  final accepted = await showDialog<bool>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (_, update) => _refundDialog(
        dialog,
        order,
        cash,
        controller.canRefundCash,
        note.trim().length >= 3,
        (value) => update(() => note = value),
        (value) => update(() => cash = value),
      ),
    ),
  );
  if (accepted != true || !context.mounted) return;
  final message = await controller.refund(order, note, cash: cash);
  if (message != null && messenger.mounted) {
    BaseSnackBar.showWith(messenger, message);
  }
}

Widget _refundDialog(
  BuildContext dialog,
  Invoice order,
  bool cash,
  bool canRefundCash,
  bool valid,
  ValueChanged<String> onNote,
  ValueChanged<bool> onCash,
) => AlertDialog(
  backgroundColor: BaseColor.surface,
  insetPadding: BaseSpacing.employeeAccountBody,
  scrollable: true,
  title: BaseIdentity(
    title: InvoiceStrings.refund,
    subtitle: order.code,
    icon: Icons.assignment_return_outlined,
    tint: BaseColor.peach,
  ),
  content: Column(
    mainAxisSize: MainAxisSize.min,
    spacing: BaseSpacing.space12,
    children: [
      BaseAmount(
        label: InvoiceStrings.refundTotal,
        amount: saleMoney(order.total),
        color: BaseColor.peach,
      ),
      const Text(InvoiceStrings.refundWarning),
      if (canRefundCash)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(SalesStrings.cash),
          value: cash,
          onChanged: onCash,
        ),
      TextField(
        decoration: const InputDecoration(hintText: InvoiceStrings.note),
        onChanged: onNote,
      ),
    ],
  ),
  actions: [
    BaseButton.action(
      role: BaseButtonRole.text,
      onPressed: () => Navigator.pop(dialog),
      child: const Text(InvoiceStrings.cancel),
    ),
    BaseButton.action(
      role: BaseButtonRole.filled,
      onPressed: valid ? () => Navigator.pop(dialog, true) : null,
      child: const Text(InvoiceStrings.refund),
    ),
  ],
);

Future<void> saveInvoicePdf(
  BuildContext context,
  InvoiceController controller,
  Invoice order,
) async {
  final message = await controller.savePdf(order);
  if (context.mounted && message != null) showProductMessage(context, message);
}
