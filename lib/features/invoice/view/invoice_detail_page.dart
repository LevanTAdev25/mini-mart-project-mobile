import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';
import 'package:mini_mart_flutter/features/invoice/view/invoice_bottom_sheet.dart';

class InvoiceDetailPage extends BaseGetWidget<InvoiceController> {
  const InvoiceDetailPage({super.key});
  @override
  String get tag => AppPages.invoiceDetail;

  @override
  Widget buildWidgets() => Builder(
    builder: (context) => saleLayout(
      context,
      title: InvoiceStrings.detail,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [Obx(() => invoiceContent(context, controller))],
      ),
    ),
  );
}
