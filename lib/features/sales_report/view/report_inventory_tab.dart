part of 'sales_report_page.dart';

/// Stock value by whether the products are still on sale.
class _InventoryTab extends StatelessWidget {
  const _InventoryTab(this.controller, this.onCheckStock);
  final SalesReportController controller;
  final VoidCallback onCheckStock;

  @override
  Widget build(BuildContext context) => Obx(
    () => _ReportList(
      onRefresh: controller.loadStock,
      children: [_scopes(), _gap, ..._results()],
    ),
  );

  Widget _scopes() => ManagerSegmented<StockScope>(
    values: StockScope.values,
    selected: controller.scope.value,
    labelOf: (scope) => switch (scope) {
      StockScope.active => ReportStrings.active,
      StockScope.inactive => ReportStrings.inactive,
      StockScope.all => ReportStrings.all,
    },
    onSelected: (scope) => controller.scope.value = scope,
  );

  List<Widget> _results() {
    if (controller.stockLoading.value) {
      return const [
        _ReportSkeleton([90, 230]),
      ];
    }
    if (controller.stockError.value case final error?) {
      return [_ReportError(error, controller.loadStock)];
    }
    final stock = controller.stock.value;
    if (stock == null) return const [];
    return [
      _value(stock),
      _gap,
      _share(stock),
      _gap,
      _note(),
      _gap,
      ManagerPrimaryButton(
        label: ReportStrings.checkStock,
        onPressed: onCheckStock,
      ),
    ];
  }

  int _inactive(StockValue stock) => math.max(0, stock.all - stock.active);

  Widget _value(StockValue stock) {
    final (amount, caption) = switch (controller.scope.value) {
      StockScope.active => (stock.active, ReportStrings.activeCaption),
      StockScope.inactive => (_inactive(stock), ReportStrings.inactiveCaption),
      StockScope.all => (stock.all, ReportStrings.allCaption),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _valueHeading(stock.at),
        BaseFitText(reportMoney(amount), style: BaseTextStyles.metric),
        Text(caption, style: _muted),
      ],
    );
  }

  Widget _valueHeading(DateTime at) => Row(
    spacing: BaseSpacing.space8,
    children: [
      const Expanded(
        child: BaseFitText(ReportStrings.stockValue, style: _muted),
      ),
      const Icon(Icons.schedule, size: 16, color: BaseColor.tetMuted),
      Flexible(
        child: BaseFitText(
          '${reportClock(at)} · ${reportDate(at)}',
          style: _muted,
        ),
      ),
    ],
  );

  Widget _share(StockValue stock) => ManagerProductCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space12,
      children: [
        const Text(ReportStrings.share, style: BaseTextStyles.sectionTitle),
        Row(
          spacing: BaseSpacing.space16,
          children: [
            _ring(stock),
            Expanded(child: _legend(stock)),
          ],
        ),
        const Divider(height: 1, color: BaseColor.reportTrack),
        ManagerInfoRow(ReportStrings.total, reportMoney(stock.all)),
      ],
    ),
  );

  Widget _ring(StockValue stock) {
    double part(int value) => stock.all <= 0 ? 0 : value / stock.all;
    final (ratio, label, color) = switch (controller.scope.value) {
      StockScope.active => (
        part(stock.active),
        ReportStrings.active,
        BaseColor.reportTeal,
      ),
      StockScope.inactive => (
        part(_inactive(stock)),
        ReportStrings.inactive,
        BaseColor.reportAmber,
      ),
      StockScope.all => (
        part(stock.all),
        ReportStrings.all,
        BaseColor.reportTeal,
      ),
    };
    return BaseDonutChart(
      parts: [
        (ratio: part(stock.active), color: BaseColor.reportTeal),
        (ratio: part(_inactive(stock)), color: BaseColor.reportAmber),
      ],
      child: Column(
        children: [
          Text(
            _percent(ratio, 2),
            style: BaseTextStyles.sectionTitle.copyWith(color: color),
          ),
          Text(label, style: _muted),
        ],
      ),
    );
  }

  Widget _legend(StockValue stock) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: BaseSpacing.space12,
    children: [
      _item(ReportStrings.active, stock.active, BaseColor.reportTeal),
      _item(ReportStrings.inactive, _inactive(stock), BaseColor.reportAmber),
    ],
  );

  Widget _item(String label, int value, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        spacing: BaseSpacing.space6,
        children: [
          _Dot(color),
          Flexible(child: BaseFitText(label, style: _muted)),
        ],
      ),
      BaseFitText(reportMoney(value), style: _bold),
    ],
  );

  Widget _note() => const Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: BaseSpacing.space8,
    children: [
      Icon(Icons.verified_user_outlined, size: 18, color: BaseColor.reportTeal),
      Expanded(child: Text(ReportStrings.stockNote, style: _muted)),
    ],
  );
}
