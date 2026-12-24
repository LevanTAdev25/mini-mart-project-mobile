part of 'sales_report_page.dart';

/// Revenue of one period beside its neighbours.
class _BusinessTab extends StatelessWidget {
  const _BusinessTab(this.controller);
  final SalesReportController controller;

  /// Amounts are kept in hundredths of a đồng.
  static const _thousand = 100000.0, _million = 100000000.0;

  @override
  Widget build(BuildContext context) => Obx(
    () => _ReportList(
      onRefresh: controller.load,
      children: [_groups(), _gap, ..._results()],
    ),
  );

  Widget _groups() => ManagerSegmented<ReportGroup>(
    values: ReportGroup.values,
    selected: controller.filter.value.group,
    labelOf: (group) => ManagerInvoiceStrings.byGroup(group.label),
    onSelected: controller.selectGroup,
  );

  List<Widget> _results() {
    if (controller.isShowLoading.value) {
      return const [
        _ReportSkeleton([280, 210]),
      ];
    }
    if (controller.error.value case final error?) {
      return [_ReportError(error, controller.load)];
    }
    final point = controller.point;
    if (point == null) return [_empty()];
    return [_chartCard(point), _gap, _ProfitCard(point.row)];
  }

  Widget _empty() => const ManagerProductCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BaseSpacing.space6,
      children: [
        Text(ReportStrings.empty, style: BaseTextStyles.sectionTitle),
        Text(ReportStrings.suggestion, style: _muted),
      ],
    ),
  );

  Widget _chartCard(ReportPoint point) => ManagerProductCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space6,
      children: [_heading(point), _revenue(point.row), ..._chart(point)],
    ),
  );

  Widget _heading(ReportPoint point) => Row(
    spacing: BaseSpacing.space8,
    children: [
      const Expanded(
        child: BaseFitText(ManagerInvoiceStrings.netSales, style: _muted),
      ),
      Flexible(
        child: _DateButton(
          label: point.title,
          value: controller.anchor,
          onPicked: controller.pickAnchor,
          icon: controller.filter.value.group == ReportGroup.shift
              ? Icons.schedule
              : Icons.calendar_month_outlined,
        ),
      ),
    ],
  );

  Widget _revenue(ReportRow row) => Row(
    spacing: BaseSpacing.space8,
    children: [
      Expanded(
        child: BaseFitText(
          reportMoney(row.revenue),
          style: BaseTextStyles.metric,
        ),
      ),
      Flexible(
        child: Align(
          alignment: Alignment.centerRight,
          heightFactor: 1,
          child: ManagerStatusBadge(ReportStrings.completed(row.orders)),
        ),
      ),
    ],
  );

  List<Widget> _chart(ReportPoint point) {
    final points = controller.points;
    final max = points.fold<int>(
      0,
      (top, item) => item.row.revenue > top ? item.row.revenue : top,
    );
    final small = max > 0 && max < _million;
    final unit = small ? _thousand : _million;
    return [
      Row(
        spacing: BaseSpacing.space8,
        children: [
          Expanded(child: Text(point.caption, style: _muted)),
          Text(
            small ? ReportStrings.thousand : ReportStrings.million,
            style: _muted,
          ),
        ],
      ),
      BaseBarChart(
        selected: controller.selected.value,
        onSelected: (index) => controller.selected.value = index,
        bars: [
          for (final item in points)
            (
              label: item.label,
              value: _decimal(item.row.revenue / unit, 2),
              ratio: max == 0 ? 0 : item.row.revenue / max,
            ),
        ],
      ),
    ];
  }
}

/// Cost, profit and the losses of the chosen period.
class _ProfitCard extends StatelessWidget {
  const _ProfitCard(this.row);
  final ReportRow row;

  @override
  Widget build(BuildContext context) => ManagerProductCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space8,
      children: [
        _amounts(),
        ..._margin(),
        if (row.missing > 0)
          Text(
            ReportStrings.missing(row.missing),
            style: _muted.copyWith(color: BaseColor.tetAmberIcon),
          ),
        const Divider(height: 1, color: BaseColor.reportTrack),
        _line(
          Icons.replay,
          ReportStrings.refunded(row.refundedCount),
          row.refundedTotal,
        ),
        _line(
          Icons.inventory_2_outlined,
          ReportStrings.inventoryLoss,
          row.inventoryLoss,
          alert: (row.inventoryLoss ?? 0) > 0,
        ),
      ],
    ),
  );

  Widget _amounts() => Row(
    spacing: BaseSpacing.space8,
    children: [
      _amount(ReportStrings.cost, row.cost, BaseColor.reportSlate),
      _amount(
        ReportStrings.profit,
        row.profit,
        BaseColor.posGreen,
        BaseColor.posGreen,
      ),
    ],
  );

  Widget _amount(String label, int? value, Color dot, [Color? color]) =>
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: BaseSpacing.space4,
          children: [
            Row(
              spacing: BaseSpacing.space6,
              children: [
                _Dot(dot),
                Flexible(child: BaseFitText(label, style: _muted)),
              ],
            ),
            BaseFitText(
              value == null ? ReportStrings.unavailable : reportMoney(value),
              style: BaseTextStyles.sectionTitle.copyWith(color: color),
            ),
          ],
        ),
      );

  List<Widget> _margin() {
    final cost = row.cost;
    final profit = row.profit;
    if (cost == null || profit == null || row.revenue <= 0) return const [];
    return [
      _split(cost, profit),
      Row(
        children: [
          const Expanded(child: Text(ReportStrings.margin, style: _muted)),
          Text(
            _percent(profit / row.revenue, 1),
            style: _bold.copyWith(color: BaseColor.posGreen),
          ),
        ],
      ),
    ];
  }

  Widget _split(int cost, int profit) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: SizedBox(
      height: 8,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          if (cost > 0) _part(cost, BaseColor.reportSlate),
          if (profit > 0) _part(profit, BaseColor.posGreen),
        ],
      ),
    ),
  );

  Widget _part(int value, Color color) => Expanded(
    flex: math.max(1, value ~/ 100),
    child: ColoredBox(color: color),
  );

  Widget _line(IconData icon, String label, int? value, {bool alert = false}) =>
      Row(
        spacing: BaseSpacing.space8,
        children: [
          Icon(icon, size: 18, color: BaseColor.tetMuted),
          Expanded(child: Text(label, style: _muted)),
          Text(
            value == null ? ReportStrings.unavailable : reportMoney(value),
            style: _bold.copyWith(color: alert ? BaseColor.tetRedIcon : null),
          ),
        ],
      );
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
