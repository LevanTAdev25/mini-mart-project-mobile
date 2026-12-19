import 'package:flutter/material.dart';
import 'package:get/get.dart';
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

  Widget _body() {
    final order = controller.detail.value;
    if (order == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(controller.error.value ?? InvoiceStrings.error),
            TextButton(
              onPressed: controller.retry,
              child: const Text(SalesStrings.retry),
            ),
          ],
        ),
      );
    }
    return ListView(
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
      ],
    );
  }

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
    ProductPanel(
      color: BaseColor.lime,
      child: ProductSection(
        title: SalesStrings.total,
        trailing: saleMoney(order.total),
      ),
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
