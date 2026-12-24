import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/features/invoice/invoice_pdf.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/sales_report_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import '../controller/sales_report_controller.dart';
import '../model/sales_report.dart';

part 'sales_report_filter_page.dart';
part 'product_stats_page.dart';

const _bold = BaseTextStyles.itemTitle;
const _muted = BaseTextStyles.caption;
final _badge = BaseTextStyles.button.copyWith(color: BaseColor.primary);
const _gap = SizedBox(height: BaseSpacing.space12);

abstract class _ReportPage extends BaseGetWidget<SalesReportController> {
  const _ReportPage({super.key, this.tabController, this.onBack});

  final SalesReportController? tabController;
  final VoidCallback? onBack;

  @override
  SalesReportController get controller => tabController ?? super.controller;

  Widget layout(String title, Widget body, Widget button) {
    return BaseWidget(
      backgroundColor: BaseColor.canvas,
      appBar: BaseAppBar.section(title: title, onBack: onBack),
      body: _constrain(body),
      footer: ColoredBox(
        color: BaseColor.surface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: BaseSpacing.employeeAccountFooter,
            child: _constrain(button),
          ),
        ),
      ),
    );
  }

  Widget _constrain(Widget child) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: BaseSize.contentMaxWidth),
      child: child,
    ),
  );

  Widget header(String badge, String title, String description) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: BaseSpacing.space4,
    children: [
      Text(badge, style: _badge),
      Text(title, style: BaseTextStyles.screenTitle),
      Text(description, style: _muted),
    ],
  );
}

class SalesReportPage extends _ReportPage {
  const SalesReportPage({super.key, super.tabController, super.onBack});

  @override
  Widget buildWidgets() => Builder(
    builder: (context) => layout(
      StringValue.dashboardReportCard,
      Obx(() => _body(context)),
      Obx(
        () => BaseButton(
          width: double.infinity,
          label: ReportStrings.change,
          onPressed: controller.isShowLoading.value
              ? null
              : () => _openFilters(context),
        ),
      ),
    ),
  );

  void _openFilters(BuildContext context) {
    controller.edit();
    _openPage(context, _ReportFilterPage(tabController: tabController));
  }

  void _openPage(BuildContext context, Widget page) {
    if (tabController == null) {
      Get.to<void>(() => page);
      return;
    }
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
  }

  Widget _body(BuildContext context) {
    final report = controller.report.value;
    final count = report?.rows.length ?? 0;
    return ListView.builder(
      padding: BaseSpacing.dashboardBody,
      itemCount: count + 1,
      itemBuilder: (context, index) {
        if (index == 0) return Obx(() => _overview(context, report));
        return Padding(
          padding: const EdgeInsets.only(top: BaseSpacing.space8),
          child: _row(report!.rows[index - 1]),
        );
      },
    );
  }

  Widget _overview(BuildContext context, SalesReport? report) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      header(
        ReportStrings.report,
        ReportStrings.title,
        ReportStrings.description,
      ),
      _gap,
      _filter(context),
      if (report != null) _tools(context),
      _gap,
      if (controller.isShowLoading.value)
        Center(child: BaseWidget.buildLoading())
      else if (controller.error.value case final String error)
        _card([
          Text(error),
          BaseButton.action(
            role: BaseButtonRole.text,
            onPressed: controller.load,
            child: const Text(StringValue.dashboardRetry),
          ),
        ])
      else if (report == null || report.rows.isEmpty)
        _empty()
      else ...[
        _summary(report),
        _gap,
        Text(
          ReportStrings.results(controller.filter.value.group.label),
          style: BaseTextStyles.sectionTitle,
        ),
      ],
    ],
  );

  Widget _tools(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: BaseSpacing.space8),
    child: Wrap(
      spacing: BaseSpacing.space8,
      runSpacing: BaseSpacing.space4,
      children: [
        BaseButton.action(
          role: BaseButtonRole.report,

          onPressed: controller.isLoadingOverlay.value
              ? null
              : () {
                  controller.statistics();
                  _openPage(
                    context,
                    _ProductStatsPage(tabController: tabController),
                  );
                },
          icon: const Icon(Icons.bar_chart),
          child: const Text(ReportStrings.details),
        ),
        if (InvoicePdf.supported)
          BaseButton.action(
            role: BaseButtonRole.exportReport,

            onPressed: controller.isLoadingOverlay.value ? null : _export,
            icon: const Icon(Icons.download),
            child: const Text(ReportStrings.export),
          ),
        if (controller.isLoadingOverlay.value) const LinearProgressIndicator(),
      ],
    ),
  );

  Future<void> _export() async {
    final c = controller;
    final message = await c.export();
    if (message != null && !c.isClosed) {
      Get.rawSnackbar(message: message);
    }
  }

  Widget _filter(BuildContext context) => Material(
    color: BaseColor.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(BaseSize.radius12),
      side: const BorderSide(color: BaseColor.outline),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: controller.isShowLoading.value
          ? null
          : () => _openFilters(context),
      child: Padding(
        padding: const EdgeInsets.all(BaseSpacing.space12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(ReportStrings.filters, style: _bold),
                  Text(controller.filter.value.summary, style: _muted),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: BaseColor.primary),
          ],
        ),
      ),
    ),
  );

  Widget _summary(SalesReport report) => Container(
    padding: const EdgeInsets.all(BaseSpacing.space16),
    decoration: BoxDecoration(
      color: BaseColor.deepPurple,
      borderRadius: BorderRadius.circular(BaseSize.radius18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BaseSpacing.space4,
      children: [
        Text(
          ReportStrings.total,
          style: _badge.copyWith(color: BaseColor.white),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            reportMoney(report.revenue),
            style: BaseTextStyles.metric.copyWith(color: BaseColor.white),
          ),
        ),
        Text(
          ReportStrings.completed(report.orders),
          style: _muted.copyWith(color: BaseColor.lavender),
        ),
      ],
    ),
  );

  Widget _empty() => _card([
    Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BaseSpacing.space8,
        vertical: BaseSpacing.space4,
      ),
      decoration: BoxDecoration(
        color: BaseColor.lavender,
        borderRadius: BorderRadius.circular(BaseSize.radius12),
      ),
      child: Text(ReportStrings.completed(0).toUpperCase(), style: _badge),
    ),
    Text(ReportStrings.empty, style: BaseTextStyles.sectionTitle),
    const Text(ReportStrings.suggestion, style: _muted),
  ]);

  Widget _card(List<Widget> children) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: BaseSpacing.space14,
      vertical: BaseSpacing.space10,
    ),
    decoration: BoxDecoration(
      color: BaseColor.surface,
      borderRadius: BorderRadius.circular(BaseSize.radius18),
      border: Border.all(color: BaseColor.outline),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BaseSpacing.space4,
      children: children,
    ),
  );

  Widget _row(ReportRow row) => _card([
    Text(ReportStrings.row(row.bucket, row.orders), style: _bold),
    _amount(ReportStrings.revenue, reportMoney(row.revenue)),
    if (row.refundedCount case final count?)
      _amount(ReportStrings.refundedCount, count.toString()),
    if (row.refundedTotal case final refunded?)
      _amount(ReportStrings.refundedTotal, reportMoney(refunded)),
    if (row.inventoryLoss case final loss?)
      _amount(ReportStrings.inventoryLoss, reportMoney(loss)),
    if (row.netProfit case final profit?)
      _amount(ReportStrings.netProfit, reportMoney(profit)),
    if (row.missing > 0) ...[
      _amount(
        '${ReportStrings.cost} / ${ReportStrings.profit}',
        ReportStrings.unavailable,
      ),
      Text(
        ReportStrings.missing(row.missing),
        style: _badge.copyWith(color: Colors.brown.shade800, fontSize: 12),
      ),
    ] else ...[
      _amount(ReportStrings.cost, reportMoney(row.cost!)),
      _amount(ReportStrings.profit, reportMoney(row.profit!)),
    ],
  ]);

  Widget _amount(String label, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Flexible(child: Text(label, style: _muted)),
      Flexible(
        child: Text(
          value,
          style: BaseTextStyles.itemTitle,
          textAlign: TextAlign.end,
        ),
      ),
    ],
  );
}
