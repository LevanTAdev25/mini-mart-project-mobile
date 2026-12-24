part of 'sales_report_page.dart';

class _ProductStatsPage extends _ReportPage {
  const _ProductStatsPage({super.tabController});
  @override
  Widget buildWidgets() =>
      ProductLayout(title: ReportStrings.details, body: Obx(_body));

  Widget _body() {
    if (controller.isLoadingOverlay.value) {
      return Center(child: BaseWidget.buildLoading());
    }
    final value = controller.inventory.value;
    final error = controller.statsError.value;
    return ListView(
      padding: BaseSpacing.employeeAccountBody,
      children: [
        if (value != null) _valueCard(value),
        SwitchListTile(
          title: const Text(ReportStrings.includeInactive),
          value: controller.includeInactive.value,
          onChanged: (include) {
            controller.includeInactive.value = include;
            controller.statistics(quantity: controller.byQuantity.value);
          },
        ),
        const SizedBox(height: BaseSpacing.space24),
        if (error != null)
          BaseNotice(
            error,
            retry: () =>
                controller.statistics(quantity: controller.byQuantity.value),
          )
        else if (controller.filter.value.shiftId.isNotEmpty)
          const BaseNotice(ReportStrings.topDates, icon: Icons.date_range)
        else
          ..._ranking(),
      ],
    );
  }

  Widget _valueCard(int value) => Container(
    padding: const EdgeInsets.all(BaseSpacing.space18),
    decoration: BoxDecoration(
      color: BaseColor.deepPurple,
      borderRadius: BorderRadius.circular(BaseSize.radius22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BaseSpacing.space12,
      children: [
        _valueHeading(),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            reportMoney(value),
            style: BaseTextStyles.metric.copyWith(color: BaseColor.white),
          ),
        ),
        const Text(
          ReportStrings.current,
          style: TextStyle(color: BaseColor.lavender, fontSize: 12),
        ),
      ],
    ),
  );

  Widget _valueHeading() => const Row(
    spacing: BaseSpacing.space12,
    children: [
      CircleAvatar(
        backgroundColor: BaseColor.lime,
        foregroundColor: BaseColor.deepPurple,
        child: Icon(Icons.warehouse_outlined),
      ),
      Expanded(
        child: Text(
          ReportStrings.valuation,
          style: TextStyle(color: BaseColor.white, fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );

  List<Widget> _ranking() {
    final qty = controller.byQuantity.value;
    final products = controller.best;
    int metric(BestSeller p) => qty ? p.qty : p.revenue;
    final max = products.fold<int>(0, (n, p) => metric(p) > n ? metric(p) : n);
    return [
      Text(ReportStrings.top, style: BaseTextStyles.sectionTitle),
      Text(controller.filter.value.summary, style: _muted),
      _gap,
      BaseSegments<bool>(
        labels: const {
          false: ReportStrings.revenue,
          true: ReportStrings.quantity,
        },
        selected: qty,
        onChanged: (v) => controller.statistics(quantity: v),
      ),
      if (products.isEmpty) const BaseNotice(ReportStrings.empty),
      for (final (i, p) in products.indexed) ...[
        _gap,
        _rank(
          i,
          p.name,
          qty ? p.qty.toString() : reportMoney(p.revenue),
          max == 0 ? 0 : metric(p) / max,
        ),
        if (p.grossRevenue case final gross?)
          Text(
            '${ReportStrings.grossRevenue} · ${reportMoney(gross)}\n'
            '${ReportStrings.netRevenue} · ${reportMoney(p.revenue)}',
            style: _muted,
          ),
      ],
    ];
  }

  Widget _rankNumber(int i) => CircleAvatar(
    radius: BaseSize.radius18,
    backgroundColor: switch (i) {
      0 => BaseColor.lime,
      1 => BaseColor.peach,
      _ => BaseColor.lavender,
    },
    child: Text('${i + 1}', style: _bold),
  );

  Widget _rank(int i, String name, String amount, double ratio) => ProductPanel(
    child: Row(
      spacing: BaseSpacing.space12,
      children: [
        _rankNumber(i),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: BaseSpacing.space6,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: BaseSpacing.space8,
                children: [
                  Text(name, style: _bold),
                  Text(amount, style: _bold.copyWith(color: BaseColor.primary)),
                ],
              ),
              LinearProgressIndicator(
                value: ratio,
                color: BaseColor.primary,
                backgroundColor: BaseColor.paleLavender,
                minHeight: BaseSpacing.space8,
                borderRadius: BorderRadius.circular(BaseSize.radius12),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
