import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';

typedef BaseBar = ({String label, String value, double ratio});

/// Columns to compare; choosing one highlights it.
class BaseBarChart extends StatelessWidget {
  const BaseBarChart({
    super.key,
    required this.bars,
    required this.selected,
    required this.onSelected,
  });

  static const _height = 140.0;
  static const _barWidth = 26.0;

  final List<BaseBar> bars;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      for (final (index, bar) in bars.indexed)
        Expanded(child: _button(index, bar)),
    ],
  );

  Widget _button(int index, BaseBar bar) => BaseButton.decorated(
    onPressed: () => onSelected(index),
    selected: index == selected,
    semanticLabel: '${bar.label} ${bar.value}',
    height: _height,
    targetHeight: _height,
    child: SizedBox(height: _height, child: _column(bar, index == selected)),
  );

  Widget _column(BaseBar bar, bool active) {
    final style = (active ? BaseTextStyles.button : BaseTextStyles.caption)
        .copyWith(
          color: active ? BaseColor.tetBurgundy : BaseColor.tetNavMuted,
        );
    return Column(
      spacing: BaseSpacing.space6,
      children: [
        Expanded(child: _stack(bar, style, active)),
        BaseFitText(bar.label, alignment: Alignment.center, style: style),
      ],
    );
  }

  Widget _stack(BaseBar bar, TextStyle style, bool active) => Column(
    mainAxisAlignment: MainAxisAlignment.end,
    spacing: BaseSpacing.space4,
    children: [
      BaseFitText(bar.value, alignment: Alignment.center, style: style),
      Flexible(
        child: FractionallySizedBox(
          heightFactor: bar.ratio.clamp(0.04, 1.0),
          child: Container(
            width: _barWidth,
            decoration: BoxDecoration(
              color: active ? BaseColor.tetBurgundy : BaseColor.reportBar,
              borderRadius: BorderRadius.circular(7),
            ),
          ),
        ),
      ),
    ],
  );
}
