import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/features/invoice/invoice_pdf.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';

class InvoiceDetailPage extends BaseGetWidget<InvoiceController> {
  const InvoiceDetailPage({super.key});
  @override
  String get tag => AppPages.invoiceDetail;

  @override
  Widget buildWidgets() => ProductLayout(
    title: InvoiceStrings.detail,
    body: baseShowLoading(_body),
    footer: InvoicePdf.supported
        ? Builder(builder: (context) => Obx(() => _footer(context)))
        : null,
  );

  Widget _footer(BuildContext context) {
    final order = controller.detail.value;
    if (order == null) return const SizedBox.shrink();
    return SaleFooter(
      label: InvoiceStrings.save,
      icon: Icons.download_outlined,
      loading: controller.isLoadingOverlay.value,
      onPressed: () async {
        final message = await controller.savePdf(order);
        if (context.mounted && message != null) {
          showProductMessage(context, message);
        }
      },
    );
  }

  Future<void> _confirm(BuildContext context, Invoice order) async {
    final messenger = ScaffoldMessenger.of(context);
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialog) => _refundDialog(dialog, order),
    );
    if (accepted != true || !context.mounted) return;
    final message = await controller.refund(order);
    if (message != null && messenger.mounted) {
      BaseSnackBar.showWith(messenger, message);
    }
  }

  Widget _refundDialog(BuildContext dialog, Invoice order) => AlertDialog(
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
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(dialog),
        child: const Text(InvoiceStrings.cancel),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(dialog, true),
        child: const Text(InvoiceStrings.refund),
      ),
    ],
  );

  Widget _body() {
    final order = controller.detail.value;
    if (order == null) {
      return Center(
        child: BaseNotice(
          controller.error.value ?? InvoiceStrings.error,
          retry: controller.retry,
        ),
      );
    }
    return _details(order);
  }

  Widget _details(Invoice order) => ListView(
    padding: BaseSpacing.employeeAccountBody,
    children: [
      ProductHeading(
        eyebrow: InvoiceStrings.status(order.status),
        title: order.code,
        subtitle:
            '${InvoiceStrings.time(order.createdAt)}\n${InvoiceStrings.staff(order.cashierId, order.shiftId)}',
      ),
      const SizedBox(height: BaseSpacing.space14),
      _items(order),
      const SizedBox(height: BaseSpacing.space12),
      ..._payment(order),
      const SizedBox(height: BaseSpacing.space16),
      if (controller.refundable)
        Builder(
          builder: (context) => OutlinedButton.icon(
            icon: const Icon(Icons.assignment_return_outlined),
            onPressed: controller.isLoadingOverlay.value
                ? null
                : () => _confirm(context, order),
            label: const Text(InvoiceStrings.refund),
          ),
        ),
    ],
  );

  Widget _items(Invoice order) => ProductPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in order.items) ...[
          ProductSection(title: item.product, trailing: saleMoney(item.total)),
          Text(InvoiceStrings.quantity(item)),
          const Divider(),
        ],
        ProductSection(
          title: InvoiceStrings.subtotal,
          trailing: saleMoney(order.subtotal),
        ),
        ProductSection(
          title: InvoiceStrings.discount,
          trailing: saleMoney(order.discount),
        ),
      ],
    ),
  );

  List<Widget> _payment(Invoice order) => [
    BaseAmount(
      label: order.status == 'REFUNDED'
          ? InvoiceStrings.refundTotal
          : SalesStrings.total,
      amount: saleMoney(order.total),
      color: order.status == 'REFUNDED' ? BaseColor.peach : BaseColor.lime,
    ),
    const SizedBox(height: BaseSpacing.space14),
    const ProductSection(title: SalesStrings.payment),
    for (final payment in order.payments)
      Padding(
        padding: const EdgeInsets.only(top: BaseSpacing.space10),
        child: ProductSection(
          title: InvoiceStrings.method(payment.method),
          trailing: saleMoney(payment.amount),
        ),
      ),
  ];
}
