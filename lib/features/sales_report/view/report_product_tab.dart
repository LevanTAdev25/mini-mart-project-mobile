part of 'sales_report_page.dart';

/// The three best sellers of one day, before or after discounts.
class _ProductTab extends StatelessWidget {
  const _ProductTab(this.controller);
  final SalesReportController controller;

  static const _colors = [
    BaseColor.tetBurgundy,
    BaseColor.reportBlue,
    BaseColor.reportTeal,
  ];

  @override
  Widget build(BuildContext context) => Obx(
    () => _ReportList(
      onRefresh: controller.loadProducts,
      children: [_sides(), _gap, _heading(), _gap, ..._results()],
    ),
  );

  Widget _sides() => ManagerSegmented<bool>(
    values: const [false, true],
    selected: controller.beforeDiscount.value,
    labelOf: (before) =>
        before ? ReportStrings.beforeDiscount : ReportStrings.afterDiscount,
    onSelected: (before) => controller.beforeDiscount.value = before,
  );

  Widget _heading() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        spacing: BaseSpacing.space8,
        children: [
          const Expanded(
            child: BaseFitText(
              ReportStrings.top,
              style: BaseTextStyles.sectionTitle,
            ),
          ),
          Flexible(
            child: _DateButton(
              label: reportDate(controller.productDate.value),
              value: controller.productDate.value,
              onPicked: controller.pickProductDate,
            ),
          ),
        ],
      ),
      Text(
        controller.beforeDiscount.value
            ? ReportStrings.sortedBefore
            : ReportStrings.sortedAfter,
        style: _muted,
      ),
    ],
  );

  List<Widget> _results() {
    if (controller.productLoading.value) {
      return const [
        _ReportSkeleton([230, 140]),
      ];
    }
    if (controller.productError.value case final error?) {
      return [_ReportError(error, controller.loadProducts)];
    }
    final items = controller.topProducts;
    if (items.isEmpty) {
      return const [ManagerNoticeBanner(message: ReportStrings.noProducts)];
    }
    return [
      _ranking(items),
      if (items.every((item) => item.grossRevenue != null)) ...[
        _gap,
        _comparison(items),
        _gap,
        const Text(
          ReportStrings.discountNote,
          textAlign: TextAlign.center,
          style: _muted,
        ),
      ],
    ];
  }

  int _shown(BestSeller item) => controller.beforeDiscount.value
      ? item.grossRevenue ?? item.revenue
      : item.revenue;

  Widget _ranking(List<BestSeller> items) => ManagerProductCard(
    child: Column(
      spacing: BaseSpacing.space12,
      children: [
        for (final (index, item) in items.indexed) ...[
          if (index > 0) const Divider(height: 1, color: BaseColor.reportTrack),
          _rank(index, item, _shown(items.first)),
        ],
      ],
    ),
  );

  Widget _rank(int index, BestSeller item, int max) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: BaseSpacing.space8,
    children: [
      Row(
        spacing: BaseSpacing.space8,
        children: [
          _number(index),
          Expanded(child: Text(item.name, style: _bold)),
          Text(reportMoney(_shown(item)), style: _bold),
        ],
      ),
      LinearProgressIndicator(
        value: max <= 0 ? 0 : _shown(item) / max,
        color: _colors[index],
        backgroundColor: BaseColor.posChip,
        minHeight: 9,
        borderRadius: BorderRadius.circular(5),
      ),
    ],
  );

  Widget _number(int index) => Container(
    constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: _colors[index].withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text('${index + 1}', style: _bold.copyWith(color: _colors[index])),
  );

  Widget _comparison(List<BestSeller> items) {
    final gross = items.fold<int>(0, (sum, item) => sum + item.grossRevenue!);
    final net = items.fold<int>(0, (sum, item) => sum + item.revenue);
    final before = controller.beforeDiscount.value;
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BaseSpacing.space8,
        children: [
          const Text(ReportStrings.compare, style: BaseTextStyles.sectionTitle),
          const Divider(height: 1, color: BaseColor.reportTrack),
          _total(ReportStrings.beforeDiscount, reportMoney(gross), before),
          _total(ReportStrings.discount, _discount(gross - net), false),
          _total(ReportStrings.afterDiscount, reportMoney(net), !before),
        ],
      ),
    );
  }

  String _discount(int amount) =>
      amount > 0 ? ReportStrings.negative(reportMoney(amount)) : reportMoney(0);

  Widget _total(String label, String value, bool highlighted) {
    final color = highlighted ? BaseColor.tetBurgundy : null;
    return Row(
      spacing: BaseSpacing.space8,
      children: [
        Expanded(
          child: Text(
            label,
            style: highlighted ? _bold.copyWith(color: color) : _muted,
          ),
        ),
        Text(value, style: _bold.copyWith(color: color)),
      ],
    );
  }
}
