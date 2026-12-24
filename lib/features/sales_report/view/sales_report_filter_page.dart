part of 'sales_report_page.dart';

class _ReportFilterPage extends _ReportPage {
  const _ReportFilterPage({super.tabController});

  @override
  Widget buildWidgets() => layout(
    ReportStrings.filters,
    ListView(
      padding: BaseSpacing.dashboardBody,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        header(
          ReportStrings.report,
          ReportStrings.filterTitle,
          ReportStrings.filterDescription,
        ),
        _gap,
        Text(ReportStrings.group, style: _bold.copyWith(fontSize: 16)),
        const SizedBox(height: BaseSpacing.space6),
        Obx(_groups),
        _gap,
        Obx(_dates),
        _gap,
        BaseTextFormField(
          label: ReportStrings.shiftId,
          hintText: ReportStrings.hint,
          controller: controller.shift,
          keyboardType: TextInputType.number,
        ),
        Obx(_validation),
        _gap,
        _help(),
      ],
    ),
    Builder(
      builder: (context) => BasePrimaryButton(
        label: ReportStrings.apply,
        onPressed: () {
          if (controller.apply()) Navigator.of(context).pop();
        },
      ),
    ),
  );

  Widget _groups() => Row(
    spacing: BaseSpacing.space8,
    children: [
      for (final group in ReportGroup.values)
        Expanded(
          child: Semantics(
            selected: controller.group.value == group,
            child: FilledButton(
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                backgroundColor: controller.group.value == group
                    ? BaseColor.primary
                    : BaseColor.lavender,
                foregroundColor: controller.group.value == group
                    ? BaseColor.white
                    : BaseColor.primary,
              ),
              onPressed: () => controller.group.value = group,
              child: Text(group.label),
            ),
          ),
        ),
    ],
  );

  Widget _dates() => Row(
    spacing: BaseSpacing.space8,
    children: [
      _date(ReportStrings.from, controller.from),
      _date(ReportStrings.to, controller.to),
    ],
  );

  Widget _clear(BuildContext context, Rxn<DateTime> field) => IconButton(
    tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
    icon: const Icon(Icons.close, size: BaseSize.icon16),
    onPressed: () => field.value = null,
  );

  Widget _date(String label, Rxn<DateTime> field) {
    final value = field.value;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: _bold.copyWith(fontSize: 12)),
          const SizedBox(height: BaseSpacing.space4),
          Material(
            color: BaseColor.surface,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: BaseColor.outline),
              borderRadius: BorderRadius.circular(BaseSize.radius12),
            ),
            child: Builder(
              builder: (context) => InkWell(
                onTap: () => _pick(context, field),
                child: Row(
                  children: [
                    const SizedBox(width: BaseSpacing.space8),
                    Expanded(child: _dateText(value)),
                    if (value != null)
                      _clear(context, field)
                    else
                      const SizedBox(height: kMinInteractiveDimension),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateText(DateTime? value) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(
      value == null ? ReportStrings.pick : reportDate(value),
      style: _muted,
    ),
  );

  Future<void> _pick(BuildContext context, Rxn<DateTime> field) async {
    final date = await showDatePicker(
      context: context,
      initialDate:
          field.value ??
          controller.from.value ??
          controller.to.value ??
          currentMonth(DateTime.now()).from,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (date != null && context.mounted) field.value = date;
  }

  Widget _validation() {
    final error = controller.validation.value;
    if (error == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Text(error, style: TextStyle(color: Get.theme.colorScheme.error)),
    );
  }

  Widget _help() => Container(
    padding: const EdgeInsets.all(BaseSpacing.space12),
    decoration: BoxDecoration(
      color: BaseColor.lavender,
      borderRadius: BorderRadius.circular(BaseSize.radius12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ReportStrings.help,
          style: _bold.copyWith(color: BaseColor.primary),
        ),
        Text(
          ReportStrings.instructions,
          style: _muted.copyWith(color: BaseColor.primary),
        ),
      ],
    ),
  );
}
