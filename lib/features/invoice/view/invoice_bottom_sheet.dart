import 'package:mini_mart_flutter/features/invoice/view/manager_invoice_detail.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/base/widget/base_network_refresh.dart';
import 'package:flutter/material.dart';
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
    builder: (controller) => BaseNetworkRefresh(
      controller: controller,
      refresh: controller.reload,
      child: Obx(
        () => PopScope(
          canPop: !controller.isLoadingOverlay.value,
          child: invoiceContent(context, controller, sheet: true),
        ),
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
    return saleSkeleton(rows: 4, icon: false);
  }
  final order = controller.detail.value;
  if (order == null) {
    return BaseNotice(
      controller.error.value ?? InvoiceStrings.error,
      retry: controller.retry,
      cashier: !controller.canRefund,
    );
  }
  if (controller.canRefund) {
    return managerInvoiceContent(context, controller, order, sheet: sheet);
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      if (sheet) Text(InvoiceStrings.detail, style: BaseTextStyles.screenTitle),
      _invoiceSummary(order),
      Text(CashierStrings.soldItems, style: BaseTextStyles.sectionTitle),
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
  if (!controller.canRefund && order.status == 'COMPLETED')
    Text(CashierStrings.returnHelp, style: BaseTextStyles.caption),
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
        Expanded(child: Text(order.code, style: BaseTextStyles.itemTitle)),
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
      style: BaseTextStyles.caption,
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
        Text(InvoiceStrings.quantity(item), style: BaseTextStyles.caption),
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

Future<void> saveInvoicePdf(
  BuildContext context,
  InvoiceController controller,
  Invoice order,
) async {
  final message = await controller.savePdf(order);
  if (context.mounted && message != null) showProductMessage(context, message);
}
