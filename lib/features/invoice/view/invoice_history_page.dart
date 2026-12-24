import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/features/invoice/view/invoice_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart'
    show shiftMoney;

class InvoiceHistoryPage extends BaseGetWidget<InvoiceController> {
  const InvoiceHistoryPage({super.key});

  @override
  Widget buildWidgets() => Builder(
    builder: (context) => saleLayout(
      context,
      title: controller.isCashierHistory
          ? InvoiceStrings.orders
          : InvoiceStrings.history,
      subtitle: controller.isCashierHistory ? CashierStrings.myOrders : null,
      body: _body(),
    ),
  );

  Widget _body() => Column(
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
  );

  (DateTimeRange?, InvoiceFilter?) get _filterKey =>
      (controller.range.value, controller.selectedFilter.value);

  Widget _list() {
    final history = controller;
    final rows = history.rows.toList();
    final error = history.error.value;
    final loading = history.isShowLoading.value;
    final more = history.hasMore.value;
    return ListView.separated(
      key: ValueKey(_filterKey),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      itemCount: rows.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: BaseSpacing.space10),
      itemBuilder: (_, index) {
        if (index < rows.length) {
          return _row(rows[index]);
        }
        if (loading) return Center(child: BaseWidget.buildLoading());
        if (error != null) {
          return BaseNotice(error, retry: history.retry);
        }
        if (rows.isEmpty) {
          return const BaseNotice(
            InvoiceStrings.empty,
            icon: Icons.receipt_long_outlined,
          );
        }
        if (more) {
          return TextButton(
            onPressed: history.more,
            child: const Text(InvoiceStrings.more),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _row(Invoice order) => Material(
    color: BaseColor.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: BaseColor.orderLine),
    ),
    clipBehavior: Clip.antiAlias,
    child: Builder(
      builder: (context) => InkWell(
        onTap: () => _openOrder(context, order),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            spacing: 12,
            children: [
              _receipt(order.status == 'REFUNDED'),
              Expanded(flex: 3, child: _description(order)),
              Expanded(flex: 2, child: _amount(order)),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _receipt(bool returned) => Container(
    height: 38,
    width: 38,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: returned ? BaseColor.returnFill : BaseColor.orderIcon,
      border: returned ? null : Border.all(color: BaseColor.orderGold),
      borderRadius: BorderRadius.circular(11),
    ),
    child: ColorFiltered(
      colorFilter: ColorFilter.mode(
        returned ? BaseColor.returnText : BaseColor.orderRed,
        BlendMode.srcIn,
      ),
      child: posIcon('receipt', 18),
    ),
  );

  Widget _description(Invoice order) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 3,
    children: [
      Text(order.code, style: posBold(13)),
      if (!controller.isCashierHistory)
        Text(
          InvoiceStrings.staff(order.cashierId, order.shiftId),
          style: posText(10, color: BaseColor.orderMuted),
        ),
      Text(
        controller.isCashierHistory
            ? '${InvoiceStrings.orderTime(order.createdAt, DateTime.now())} · ${InvoiceStrings.shift} #${order.shiftId}'
            : InvoiceStrings.time(order.createdAt),
        style: posText(10, color: BaseColor.orderMuted),
      ),
    ],
  );

  Widget _amount(Invoice order) {
    final returned = order.status == 'REFUNDED';
    final (label, foreground, fill) = switch (order.status) {
      'CANCELLED' => (
        InvoiceStrings.cancelled,
        BaseColor.loginLabel,
        BaseColor.posChip,
      ),
      'REFUNDED' => (
        InvoiceStrings.returned,
        BaseColor.returnText,
        BaseColor.returnFill,
      ),
      'COMPLETED' => (
        InvoiceStrings.done,
        BaseColor.orderGreen,
        BaseColor.posMint,
      ),
      _ => (
        InvoiceStrings.status(order.status),
        BaseColor.loginLabel,
        BaseColor.posChip,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 4,
      children: [
        Text(
          shiftMoney(order.total),
          textAlign: TextAlign.end,
          style: posBold(
            13,
            returned ? BaseColor.orderInactive : BaseColor.loginInk,
          ),
        ),
        _pill(label, foreground, fill),
      ],
    );
  }

  Widget _pill(String label, Color foreground, Color fill) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: posText(10, weight: FontWeight.w600, color: foreground),
    ),
  );

  Future<void> _openOrder(BuildContext context, Invoice order) async {
    final history = controller;
    await showInvoiceSheet(context, order.id);
    if (history.canRefund && !history.isClosed) await history.reload();
  }

  Widget _filters(BuildContext context) {
    return Column(
      children: [
        if (!controller.isCashierHistory) _dates(context),
        _statusFilters(),
      ],
    );
  }

  Widget _statusFilters() {
    final id = controller.shiftId.value;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        spacing: 8,
        children: [
          _filter(StringValue.all, InvoiceFilter.all),
          if (controller.isCashierHistory)
            _filter(
              id == null
                  ? CashierStrings.currentShift
                  : '${CashierStrings.currentShift} (#$id)',
              InvoiceFilter.currentShift,
            ),
          _filter(InvoiceStrings.done, InvoiceFilter.completed),
          _filter(InvoiceStrings.returns, InvoiceFilter.refunded),
          _filter(InvoiceStrings.cancelledOrders, InvoiceFilter.cancelled),
        ],
      ),
    );
  }

  Widget _filter(String label, InvoiceFilter filter) {
    final active =
        (controller.selectedFilter.value ?? InvoiceFilter.all) == filter;
    return Semantics(
      selected: active,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => controller.selectFilter(filter),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: _pill(
            label,
            active ? BaseColor.white : BaseColor.loginLabel,
            active ? BaseColor.orderRed : BaseColor.white,
          ),
        ),
      ),
    );
  }

  Widget _dates(BuildContext context) {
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
