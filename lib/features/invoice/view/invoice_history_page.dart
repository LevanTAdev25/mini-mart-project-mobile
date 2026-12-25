import 'package:mini_mart_flutter/features/invoice/view/manager_invoice_history.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/features/invoice/view/invoice_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/base/widget/base_date_section.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/base/widget/base_empty_state.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart'
    show shiftMoney;

class InvoiceHistoryPage extends BaseGetWidget<InvoiceController> {
  const InvoiceHistoryPage({super.key});

  @override
  RefreshCallback? get networkRefresh => controller.reload;

  @override
  Widget buildWidgets() => Builder(
    builder: (context) {
      if (!controller.isCashierHistory) {
        return ManagerInvoiceHistory(controller: controller);
      }
      return saleLayout(
        context,
        title: InvoiceStrings.orders,
        subtitle: CashierStrings.myOrders,
        body: _body(),
      );
    },
  );

  Widget _body() => Column(
    children: [
      Obx(_statusFilters),
      Expanded(
        child: RefreshIndicator(
          color: BaseColor.tetBurgundy,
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
    final rows = groupByVietnamDay(
      history.rows.toList(),
      (order) => order.createdAt,
    );
    final more = history.hasMore.value;
    final footer = _footer(rows.isEmpty, more);
    return ListView.separated(
      key: ValueKey(_filterKey),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      itemCount: rows.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: BaseSpacing.space10),
      itemBuilder: (_, index) {
        if (index < rows.length) {
          return _datedOrder(
            rows[index],
            more && rows[index].day == rows.last.day,
          );
        }
        return footer;
      },
    );
  }

  Widget _footer(bool empty, bool more) {
    if (controller.isShowLoading.value) {
      return saleSkeleton(rows: empty ? 4 : 1);
    }
    if (controller.error.value case final error?) {
      return BaseNotice(error, retry: controller.retry, cashier: true);
    }
    if (empty) {
      return const BaseEmptyState(
        title: CashierStrings.noMatchingOrders,
        description: CashierStrings.noMatchingOrdersHint,
        icon: Icons.receipt_long_outlined,
      );
    }
    if (!more) return const SizedBox.shrink();
    return BaseButton.action(
      role: BaseButtonRole.text,
      onPressed: controller.more,
      child: const Text(InvoiceStrings.more),
    );
  }

  Widget _datedOrder(DatedRow<Invoice> row, bool partial) {
    final count = row.count;
    if (count == null) return _row(row.item);
    return BaseDateSection(
      day: row.day,
      count: CashierStrings.ordersCount(count),
      partial: partial,
      child: _row(row.item),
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
            crossAxisAlignment: CrossAxisAlignment.start,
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
      Text(order.code, style: BaseTextStyles.itemTitle),
      Text(CashierStrings.orderInfo(order), style: BaseTextStyles.caption),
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
        BaseFitText(
          shiftMoney(order.total),
          alignment: Alignment.centerRight,
          style: BaseTextStyles.itemTitle.copyWith(
            color: returned ? BaseColor.orderInactive : BaseColor.loginInk,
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
      style: BaseTextStyles.caption.copyWith(color: foreground),
    ),
  );

  Future<void> _openOrder(BuildContext context, Invoice order) async {
    final history = controller;
    await showInvoiceSheet(context, order.id);
    if (history.canRefund && !history.isClosed) await history.reload();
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
      child: saleChip(
        label,
        active,
        onTap: () => controller.selectFilter(filter),
      ),
    );
  }
}
