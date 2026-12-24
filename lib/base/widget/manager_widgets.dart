import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';

/// Shared pieces of the Manager V2 design, used beside ManagerProductScaffold.
enum ManagerTone {
  danger(BaseColor.tetSoftRedBg, BaseColor.tetRedIcon),
  warning(BaseColor.tetCreamSurface, BaseColor.tetAmberIcon),
  success(BaseColor.posMint, BaseColor.posGreen),
  neutral(BaseColor.posChip, BaseColor.tetMuted);

  const ManagerTone(this.background, this.foreground);
  final Color background;
  final Color foreground;
}

class ManagerStatusBadge extends StatelessWidget {
  const ManagerStatusBadge(
    this.label, {
    super.key,
    this.tone = ManagerTone.neutral,
  });

  final String label;
  final ManagerTone tone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: tone.background,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: BaseTextStyles.caption.copyWith(color: tone.foreground),
    ),
  );
}

/// A label on the left and its value on the right.
class ManagerInfoRow extends StatelessWidget {
  const ManagerInfoRow(
    this.label,
    this.value, {
    super.key,
    this.valueColor,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: BaseSpacing.space8,
    children: [
      Expanded(
        flex: 3,
        child: Text(
          label,
          style: emphasized
              ? BaseTextStyles.itemTitle
              : BaseTextStyles.body.copyWith(color: BaseColor.tetMuted),
        ),
      ),
      Expanded(
        flex: 2,
        child: Text(
          value,
          textAlign: TextAlign.end,
          style:
              (emphasized
                      ? BaseTextStyles.sectionTitle
                      : BaseTextStyles.itemTitle)
                  .copyWith(color: valueColor),
        ),
      ),
    ],
  );
}

/// Equal-width tabs, as in "Chờ duyệt / Đang mở / Đã đóng".
class ManagerTabBar<T> extends StatelessWidget {
  const ManagerTabBar({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => BaseButton.segmented<T>(
    values: values,
    selected: selected,
    labelOf: labelOf,
    onSelected: onSelected,
    raised: true,
  );
}

/// Text tabs over one line; the underline slides to the chosen one.
class ManagerUnderlineTabs<T> extends StatelessWidget {
  const ManagerUnderlineTabs({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const Positioned(left: 0, right: 0, bottom: 0, child: _Line()),
      Positioned(left: 0, right: 0, bottom: 0, child: _indicator(context)),
      Row(children: [for (final value in values) Expanded(child: _tab(value))]),
    ],
  );

  Widget _indicator(BuildContext context) {
    final count = values.length;
    final index = values.indexOf(selected);
    return AnimatedAlign(
      alignment: AlignmentDirectional(
        count == 1 ? 0 : 2 * index / (count - 1) - 1,
        0,
      ),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      child: FractionallySizedBox(
        widthFactor: 1 / count,
        child: const _Line(color: BaseColor.tetBurgundy),
      ),
    );
  }

  Widget _tab(T value) {
    final active = value == selected;
    const appearance = BaseButtonAppearance.reportTab;
    return BaseButton.decorated(
      onPressed: () => onSelected(value),
      selected: active,
      height: BaseButtonSize.secondary,
      targetHeight: BaseButtonSize.secondary,
      appearance: appearance,
      padding: const EdgeInsets.symmetric(horizontal: BaseSpacing.space4),
      child: BaseFitText(
        labelOf(value),
        alignment: Alignment.center,
        style: BaseTextStyles.tabLabel(
          active,
        ).copyWith(color: appearance.foreground(active)),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({this.color = BaseColor.reportTrack});
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    height: 3,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}

/// Choices in one pill, the chosen one raised in white.
class ManagerSegmented<T> extends StatelessWidget {
  const ManagerSegmented({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => BaseButton.segmented<T>(
    values: values,
    selected: selected,
    labelOf: labelOf,
    onSelected: onSelected,
    raised: true,
  );
}
