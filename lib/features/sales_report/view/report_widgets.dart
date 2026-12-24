part of 'sales_report_page.dart';

/// Pull-to-refresh list shared by the three report tabs.
class _ReportList extends StatelessWidget {
  const _ReportList({required this.onRefresh, required this.children});

  final Future<void> Function() onRefresh;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    color: BaseColor.tetBurgundy,
    onRefresh: onRefresh,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: managerListPadding(context).copyWith(top: BaseSpacing.space12),
      children: children,
    ),
  );
}

class _ReportError extends StatelessWidget {
  const _ReportError(this.message, this.onRetry);

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: BaseSpacing.space12,
    children: [
      ManagerNoticeBanner(message: message),
      ManagerSecondaryButton(
        label: StringValue.dashboardRetry,
        onPressed: onRetry,
      ),
    ],
  );
}

class _ReportSkeleton extends StatelessWidget {
  const _ReportSkeleton(this.heights);
  final List<double> heights;

  @override
  Widget build(BuildContext context) => BaseSkeleton(
    placeholder: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space12,
      children: [
        for (final height in heights)
          BaseSkeleton.block(height: height, radius: 18),
      ],
    ),
    child: SizedBox(
      width: double.infinity,
      height: heights.fold<double>(
        0,
        (sum, height) => sum + height + BaseSpacing.space12,
      ),
    ),
  );
}

/// A date with an icon that opens the calendar.
class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.value,
    required this.onPicked,
    this.icon = Icons.calendar_month_outlined,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onPicked;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    heightFactor: 1,
    child: BaseButton.decorated(
      onPressed: () => _pick(context),
      height: BaseButtonSize.compact,
      targetHeight: BaseButtonSize.secondary,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: BaseSpacing.space6,
        children: [
          Icon(icon, size: 18, color: BaseColor.tetMuted),
          Flexible(child: BaseFitText(label, style: BaseTextStyles.body)),
        ],
      ),
    ),
  );

  Future<void> _pick(BuildContext context) async {
    final today = vietnamToday();
    final date = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (date != null && context.mounted) onPicked(date);
  }
}

/// Up to [places] decimals with a comma, without trailing zeros.
String _decimal(double value, int places) => value
    .toStringAsFixed(places)
    .replaceFirst(RegExp(r'\.?0+$'), '')
    .replaceFirst('.', ',');

String _percent(double ratio, int places) =>
    ReportStrings.percent(_decimal(ratio * 100, places));
