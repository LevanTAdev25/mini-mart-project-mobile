import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/manager_home_strings.dart';
import 'package:mini_mart_flutter/features/dashboard/model/manager_home_summary.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_widgets.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class ManagerRevenueChart extends StatelessWidget {
  const ManagerRevenueChart({
    super.key,
    required this.range,
    required this.bars,
    required this.selectedIndex,
    required this.loading,
    required this.onRangeChanged,
    required this.onSelectBar,
    this.refreshing = false,
  });

  final ManagerChartRange range;
  final List<RevenueBarPoint> bars;
  final int selectedIndex;
  final bool loading;
  final bool refreshing;
  final ValueChanged<ManagerChartRange> onRangeChanged;
  final ValueChanged<int> onSelectBar;

  static const _minorPerMillion = 100000000;

  @override
  Widget build(BuildContext context) {
    final maxRevenue = bars.fold<int>(
      0,
      (max, point) => point.revenue > max ? point.revenue : max,
    );
    final hasData = maxRevenue > 0;
    final useThousand = hasData && maxRevenue < _minorPerMillion;
    final showSkeleton = refreshing || loading;
    final content = _buildContent(
      maxRevenue: maxRevenue,
      hasData: hasData,
      useThousand: useThousand,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 12, 15, 12),
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BaseColor.chartBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(useThousand: useThousand),
          const SizedBox(height: 12),
          if (showSkeleton)
            BaseSkeleton(placeholder: _buildPlaceholder(), child: content)
          else
            content,
        ],
      ),
    );
  }

  Widget _buildContent({
    required int maxRevenue,
    required bool hasData,
    required bool useThousand,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!hasData)
          _buildEmpty()
        else ...[
          _ChartPlot(
            bars: bars,
            maxRevenue: maxRevenue,
            useThousand: useThousand,
            selectedIndex: _safeIndex,
            onSelectBar: onSelectBar,
          ),
          const SizedBox(height: 8),
          _buildDetailBar(bars[_safeIndex]),
        ],
      ],
    );
  }

  int get _safeIndex {
    if (bars.isEmpty) return 0;
    return selectedIndex.clamp(0, bars.length - 1);
  }

  Widget _buildHeader({required bool useThousand}) {
    final unit = useThousand
        ? ManagerHomeStrings.chartUnitThousand
        : ManagerHomeStrings.chartUnitMillion;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BaseFitText(
                ManagerHomeStrings.chartTitle,
                style: BaseTextStyles.sectionTitle,
              ),
              const SizedBox(height: 2),
              BaseFitText(
                unit,
                style: const TextStyle(
                  fontSize: 12,
                  color: BaseColor.chartMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 2,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _RangeSwitch(range: range, onChanged: onRangeChanged),
          ),
        ),
      ],
    );
  }

  Widget _buildEmpty() {
    return Container(
      constraints: const BoxConstraints(minHeight: 156),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: BaseColor.chartDetailBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: BaseColor.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: BaseColor.chartBorder),
            ),
            alignment: Alignment.center,
            child: const ManagerSvgIcon(
              StringIcon.icBarChart,
              size: 20,
              color: BaseColor.chartActiveBar,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            ManagerHomeStrings.chartEmpty,
            textAlign: TextAlign.center,
            style: BaseTextStyles.itemTitle,
          ),
          const SizedBox(height: 4),
          const Text(
            ManagerHomeStrings.chartEmptyHint,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: BaseColor.chartMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    const heights = [0.46, 0.68, 0.42, 0.74, 0.94, 0.58, 0.80];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final factor in heights)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: FractionallySizedBox(
                      heightFactor: factor,
                      child: BaseSkeleton.block(
                        height: double.infinity,
                        radius: 5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        BaseSkeleton.block(height: 30, radius: 9),
      ],
    );
  }

  Widget _buildDetailBar(RevenueBarPoint point) {
    final amount = ManagerHomeStrings.money(ShiftCash.format(point.revenue));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: BaseColor.chartDetailBg,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              point.detailLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: BaseColor.chartDetailLabel,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amount,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: BaseColor.chartActiveText,
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeSwitch extends StatelessWidget {
  const _RangeSwitch({required this.range, required this.onChanged});

  final ManagerChartRange range;
  final ValueChanged<ManagerChartRange> onChanged;

  @override
  Widget build(BuildContext context) {
    return BaseButton.rangeSelector(
      firstLabel: ManagerHomeStrings.chartSevenDays,
      secondLabel: ManagerHomeStrings.chartSixMonths,
      secondSelected: range == ManagerChartRange.sixMonths,
      onChanged: (second) => onChanged(
        second ? ManagerChartRange.sixMonths : ManagerChartRange.sevenDays,
      ),
    );
  }
}

class _ChartPlot extends StatelessWidget {
  const _ChartPlot({
    required this.bars,
    required this.maxRevenue,
    required this.useThousand,
    required this.selectedIndex,
    required this.onSelectBar,
  });

  final List<RevenueBarPoint> bars;
  final int maxRevenue;
  final bool useThousand;
  final int selectedIndex;
  final ValueChanged<int> onSelectBar;

  static const _maxBarHeight = 76.0;
  static const _plotHeight = 102.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _plotHeight + 24,
      child: Stack(
        children: [
          _buildGridLines(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < bars.length; i++)
                Expanded(
                  child: _BarColumn(
                    point: bars[i],
                    maxRevenue: maxRevenue,
                    useThousand: useThousand,
                    maxBarHeight: _maxBarHeight,
                    selected: i == selectedIndex,
                    onTap: () => onSelectBar(i),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGridLines() {
    return const Column(
      children: [
        SizedBox(height: 22),
        Divider(height: 1, color: BaseColor.chartGridLine),
        SizedBox(height: 25),
        Divider(height: 1, color: BaseColor.chartGridLine),
        SizedBox(height: 25),
        Divider(height: 1, color: BaseColor.chartGridLine),
        SizedBox(height: 25),
        Divider(height: 1, color: BaseColor.chartBaseLine),
      ],
    );
  }
}

class _BarColumn extends StatelessWidget {
  const _BarColumn({
    required this.point,
    required this.maxRevenue,
    required this.useThousand,
    required this.maxBarHeight,
    required this.selected,
    required this.onTap,
  });

  final RevenueBarPoint point;
  final int maxRevenue;
  final bool useThousand;
  final double maxBarHeight;
  final bool selected;
  final VoidCallback onTap;

  static const _minorPerMillion = 100000000.0;
  static const _minorPerThousand = 100000.0;
  static const _minorHundredThousand = 10000000;

  @override
  Widget build(BuildContext context) {
    final ratio = maxRevenue <= 0 ? 0.0 : point.revenue / maxRevenue;
    final barHeight = point.revenue <= 0
        ? 4.0
        : (ratio * maxBarHeight).clamp(8.0, maxBarHeight);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            _formatValue(point.revenue),
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected
                  ? BaseColor.chartActiveText
                  : BaseColor.chartMuted,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 24,
            height: barHeight,
            decoration: BoxDecoration(
              color: selected ? BaseColor.chartActiveBar : BaseColor.chartBar,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(5),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            point.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: selected ? 12 : 11.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected
                  ? BaseColor.chartActiveText
                  : BaseColor.chartMuted,
            ),
          ),
        ],
      ),
    );
  }

  String _formatValue(int minorUnits) {
    if (minorUnits <= 0) return '0';
    if (useThousand) {
      final thousands = minorUnits / _minorPerThousand;
      return _trimDecimal(thousands.toStringAsFixed(1));
    }
    if (minorUnits < _minorHundredThousand) {
      final thousands = (minorUnits / _minorPerThousand).round();
      return '${thousands < 1 ? 1 : thousands}k';
    }
    final millions = minorUnits / _minorPerMillion;
    final fixed = millions >= 10 && (minorUnits % 10000000 != 0)
        ? millions.toStringAsFixed(2)
        : millions.toStringAsFixed(1);
    return _trimDecimal(fixed);
  }

  String _trimDecimal(String raw) =>
      raw.replaceFirst(RegExp(r'\.?0+$'), '').replaceAll('.', ',');
}
