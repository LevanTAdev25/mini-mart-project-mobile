import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';

class InvoiceHistoryPage extends BaseGetWidget<InvoiceController> {
  const InvoiceHistoryPage({super.key});

  @override
  Widget buildWidgets() => ProductLayout(
    title: InvoiceStrings.history,
    body: Column(
      children: [
        Builder(builder: (context) => Obx(() => _filters(context))),
        Expanded(
          child: RefreshIndicator(
            onRefresh: controller.reload,
            child: NotificationListener<ScrollNotification>(
              onNotification: (event) {
                if (event.metrics.extentAfter < 180) controller.more();
                return false;
              },
              child: Obx(_list),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _list() {
    final rows = controller.rows.toList();
    final error = controller.error.value;
    final loading = controller.isShowLoading.value;
    final more = controller.hasMore.value;
    return ListView.separated(
      key: ValueKey(controller.range.value),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: BaseSpacing.employeeAccountBody,
      itemCount: rows.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: BaseSpacing.space10),
      itemBuilder: (_, index) {
        if (index < rows.length) return _row(rows[index]);
        if (loading) return Center(child: BaseWidget.buildLoading());
        if (error != null) {
          return Column(
            children: [
              Text(error),
              TextButton(
                onPressed: controller.retry,
                child: const Text(SalesStrings.retry),
              ),
            ],
          );
        }
        if (rows.isEmpty) {
          return const Center(child: Text(InvoiceStrings.empty));
        }
        if (more) {
          return TextButton(
            onPressed: controller.more,
            child: const Text(InvoiceStrings.more),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _row(Invoice order) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: () =>
          Get.toNamed<void>(AppPages.invoiceDetail, arguments: order.id),
      child: ProductPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProductSection(title: saleMoney(order.total)),
            Text(InvoiceStrings.time(order.createdAt)),
            const SizedBox(height: BaseSpacing.space10),
            Row(
              children: [
                Expanded(child: Text(order.code)),
                const Icon(Icons.chevron_right),
              ],
            ),
            Text(InvoiceStrings.staff(order.cashierId, order.shiftId)),
          ],
        ),
      ),
    ),
  );

  Widget _filters(BuildContext context) {
    final dates = controller.range.value;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TextButton.icon(
          onPressed: () => _pick(context),
          icon: const Icon(Icons.date_range_outlined),
          label: Text(
            dates == null
                ? InvoiceStrings.filter
                : '${InvoiceStrings.date(dates.start)} – ${InvoiceStrings.date(dates.end)}',
          ),
        ),
        if (dates != null)
          IconButton(
            tooltip: InvoiceStrings.clear,
            onPressed: () => controller.filter(null),
            icon: const Icon(Icons.close),
          ),
      ],
    );
  }

  Future<void> _pick(BuildContext context) async {
    final today = InvoiceStrings.vietnam(DateTime.now());
    final dates = await showDateRangePicker(
      context: context,
      initialDateRange: controller.range.value,
      firstDate: DateTime(1),
      lastDate: DateTime(today.year, today.month, today.day),
      currentDate: DateTime(today.year, today.month, today.day),
      helpText: InvoiceStrings.filter,
      saveText: InvoiceStrings.apply,
    );
    if (dates != null && context.mounted) await controller.filter(dates);
  }
}
