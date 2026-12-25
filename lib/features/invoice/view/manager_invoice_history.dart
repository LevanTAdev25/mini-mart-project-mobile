import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/manager_invoice_strings.dart';
import 'package:mini_mart_flutter/const/manager_shift_strings.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/invoice/view/invoice_bottom_sheet.dart';
import 'package:mini_mart_flutter/features/invoice/view/manager_invoice_filter_sheet.dart';
import 'package:mini_mart_flutter/features/invoice/view/manager_invoice_layout.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart'
    show saleMoney;

class ManagerInvoiceHistory extends StatelessWidget {
  const ManagerInvoiceHistory({super.key, required this.controller});
  final InvoiceController controller;

  @override
  Widget build(BuildContext context) => ManagerPageLayout(
    title: isManagerSession
        ? ManagerShiftStrings.hubTitle
        : InvoiceStrings.history,
    trailing: ManagerSecondaryButton(
      label: ManagerInvoiceStrings.filterAction,
      onPressed: () => showInvoiceFilterSheet(context, controller),
    ),
    body: Column(
      children: [
        if (isManagerSession) _sections(context),
        Expanded(child: _history()),
      ],
    ),
  );

  Widget _sections(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: BaseSpacing.space16),
    child: ManagerUnderlineTabs<bool>(
      values: const [true, false],
      selected: false,
      labelOf: (shifts) => shifts
          ? ManagerShiftStrings.shiftsTab
          : ManagerShiftStrings.invoicesTab,
      onSelected: (shifts) {
        if (shifts) Navigator.maybePop(context);
      },
    ),
  );

  Widget _history() => RefreshIndicator(
    color: BaseColor.tetBurgundy,
    onRefresh: controller.reload,
    child: NotificationListener<ScrollNotification>(
      onNotification: (event) {
        if (event.metrics.extentAfter < 180) controller.more();
        return false;
      },
      child: Builder(builder: (context) => Obx(() => _list(context))),
    ),
  );

  Widget _list(BuildContext context) {
    final days = _byDay(controller.rows.toList());
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: managerListPadding(context),
      children: [
        for (final day in days.entries) ...[
          Text(day.key, style: BaseTextStyles.sectionTitle),
          const SizedBox(height: BaseSpacing.space10),
          _card(context, day.value),
          const SizedBox(height: BaseSpacing.space12),
        ],
        _footer(),
      ],
    );
  }

  Map<String, List<Invoice>> _byDay(List<Invoice> rows) {
    final days = <String, List<Invoice>>{};
    for (final order in rows) {
      days.putIfAbsent(_day(order.createdAt), () => []).add(order);
    }
    return days;
  }

  String _day(DateTime instant) {
    final now = DateTime.now();
    final relative = InvoiceStrings.orderTime(instant, now).split(',').first;
    final date = InvoiceStrings.date(InvoiceStrings.vietnam(instant));
    return ManagerInvoiceStrings.dayHeading(
      relative == date ? '' : relative,
      date,
    );
  }

  Widget _card(BuildContext context, List<Invoice> rows) => ManagerProductCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Material(
      color: BaseColor.transparent,
      child: Column(
        children: [
          for (final (index, order) in rows.indexed) ...[
            if (index > 0)
              const Divider(height: 1, color: BaseColor.tetGoldBorder),
            _row(context, order),
          ],
        ],
      ),
    ),
  );

  Widget _row(BuildContext context, Invoice order) => InkWell(
    onTap: () => _open(context, order),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        spacing: BaseSpacing.space10,
        children: [
          _icon(order.status == 'REFUNDED'),
          Expanded(flex: 3, child: _description(order)),
          Expanded(flex: 2, child: _amount(order)),
          const Icon(Icons.chevron_right, color: BaseColor.tetInk),
        ],
      ),
    ),
  );

  Widget _icon(bool returned) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: BaseColor.tetCreamSurface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(
      returned ? Icons.replay_rounded : Icons.receipt_long_outlined,
      size: 20,
      color: returned ? BaseColor.tetInk : BaseColor.tetBurgundy,
    ),
  );

  Widget _description(Invoice order) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 2,
    children: [
      Text(order.code, style: BaseTextStyles.itemTitle),
      Text(_meta(order), style: BaseTextStyles.caption),
    ],
  );

  String _meta(Invoice order) {
    final time = InvoiceStrings.time(order.createdAt).split('· ').last;
    final base =
        '$time · ${InvoiceStrings.shift} #${order.shiftId} · ${InvoiceStrings.cashier} #${order.cashierId}';
    return switch (order.status) {
      'COMPLETED' => base,
      'REFUNDED' => '$base · ${InvoiceStrings.returned}',
      'CANCELLED' => '$base · ${InvoiceStrings.cancelled}',
      _ => '$base · ${InvoiceStrings.status(order.status)}',
    };
  }

  Widget _amount(Invoice order) => Text(
    saleMoney(order.total),
    textAlign: TextAlign.end,
    style: BaseTextStyles.itemTitle.copyWith(
      color: order.status == 'COMPLETED'
          ? BaseColor.tetBurgundy
          : BaseColor.tetMuted,
    ),
  );

  Widget _footer() {
    if (controller.isShowLoading.value) return _skeleton();
    final error = controller.error.value;
    if (error != null) {
      return Column(
        spacing: BaseSpacing.space12,
        children: [
          ManagerNoticeBanner(message: error),
          ManagerSecondaryButton(
            label: InvoiceStrings.more,
            onPressed: controller.retry,
          ),
        ],
      );
    }
    if (controller.rows.isEmpty) {
      return const ManagerNoticeBanner(message: InvoiceStrings.empty);
    }
    if (!controller.hasMore.value) return const SizedBox.shrink();
    return ManagerSecondaryButton(
      label: InvoiceStrings.more,
      onPressed: controller.more,
    );
  }

  Widget _skeleton() {
    final firstPage = controller.rows.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space10,
      children: [
        if (firstPage) BaseSkeleton.heading(),
        ManagerProductCard(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: BaseSkeleton.rows(height: 68, count: firstPage ? 3 : 1),
        ),
      ],
    );
  }

  Future<void> _open(BuildContext context, Invoice order) async {
    final history = controller;
    await showInvoiceSheet(context, order.id);
    if (history.canRefund && !history.isClosed) await history.reload();
  }
}
