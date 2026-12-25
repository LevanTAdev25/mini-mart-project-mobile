import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';

import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
part 'base_button_appearance.dart';

abstract final class BaseButtonSize {
  static const primary = 48.0;
  static const secondary = 44.0;
  static const compact = 36.0;
  static const icon = 48.0;
}

abstract final class BaseButtonFeedback {
  static final focusOnly = WidgetStateColor.resolveWith((states) {
    if (states.contains(WidgetState.disabled) ||
        states.contains(WidgetState.pressed)) {
      return BaseColor.transparent;
    }
    return states.contains(WidgetState.focused)
        ? BaseColor.tetMuted.withValues(alpha: 0.18)
        : BaseColor.transparent;
  });
}

enum _ButtonKind { primary, secondary, text, icon, decorated, material }

class BaseButton extends StatelessWidget {
  const BaseButton({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    double height = BaseButtonSize.primary,
    double? width,
    IconData? trailingIcon,
  }) : this._standard(
         _ButtonKind.primary,
         key,
         label,
         onPressed,
         height,
         width,
         trailingIcon,
       );

  const BaseButton.secondary({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    double height = BaseButtonSize.secondary,
    double? width,
    IconData? trailingIcon,
  }) : this._standard(
         _ButtonKind.secondary,
         key,
         label,
         onPressed,
         height,
         width,
         trailingIcon,
       );

  const BaseButton.text({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    double height = BaseButtonSize.secondary,
    double? width,
    IconData? trailingIcon,
  }) : this._standard(
         _ButtonKind.text,
         key,
         label,
         onPressed,
         height,
         width,
         trailingIcon,
       );

  const BaseButton.icon({
    Key? key,
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    double height = BaseButtonSize.icon,
    double? width,
  }) : this._standard(
         _ButtonKind.icon,
         key,
         label,
         onPressed,
         height,
         width,
         icon,
       );

  const BaseButton._standard(
    this._kind,
    Key? key,
    this.label,
    this.onPressed,
    this.height,
    this.width,
    this.trailingIcon,
  ) : child = null,
      appearance = BaseButtonAppearance.plain,
      targetHeight = height,
      targetWidth = 0,
      padding = EdgeInsets.zero,
      selected = null,
      super(key: key);

  const BaseButton.decorated({
    super.key,
    required Widget this.child,
    required this.onPressed,
    this.appearance = BaseButtonAppearance.plain,
    this.height = BaseButtonSize.primary,
    this.targetHeight = BaseButtonSize.primary,
    this.width,
    this.targetWidth = 0,
    this.padding = EdgeInsets.zero,
    this.selected,
    String? semanticLabel,
  }) : _kind = _ButtonKind.decorated,
       label = semanticLabel,
       trailingIcon = null;

  factory BaseButton.decoratedLabel({
    required String label,
    required VoidCallback? onPressed,
    BaseButtonAppearance appearance = BaseButtonAppearance.flatPrimary,
    double height = BaseButtonSize.primary,
    bool? selected,
    bool loading = false,
  }) {
    final chip = appearance == BaseButtonAppearance.chip;
    final text = chip
        ? BaseTextStyles.tabLabel(selected == true)
        : BaseTextStyles.button;
    final style = text.copyWith(color: appearance.foreground(selected == true));
    final inset = switch (appearance) {
      BaseButtonAppearance.chip => 10.0,
      BaseButtonAppearance.batch => 4.0,
      _ => 8.0,
    };
    return BaseButton.decorated(
      appearance: appearance,
      height: height,
      width: chip ? null : double.infinity,
      selected: selected,
      padding: EdgeInsets.symmetric(horizontal: inset),
      onPressed: onPressed,
      child: loading
          ? SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: style.color,
              ),
            )
          : height < BaseButtonSize.primary
          ? BaseFitText(label, alignment: Alignment.center, style: style)
          : Text(label, textAlign: TextAlign.center, style: style),
    );
  }

  const BaseButton._material(Widget content)
    : child = content,
      _kind = _ButtonKind.material,
      height = 0,
      width = null,
      onPressed = null,
      targetHeight = 0,
      targetWidth = 0,
      selected = null,
      appearance = BaseButtonAppearance.plain,
      padding = EdgeInsets.zero,
      label = null,
      trailingIcon = null;

  factory BaseButton.action({
    required BaseButtonRole role,
    required VoidCallback? onPressed,
    Widget? child,
    Widget? icon,
    String? tooltip,
    bool selected = false,
    EdgeInsetsGeometry? padding,
    BoxConstraints? constraints,
  }) {
    final iconOnly =
        role._kind == _ActionKind.icon || role._kind == _ActionKind.tonalIcon;
    assert(iconOnly ? icon != null : child != null);
    return BaseButton._material(
      Builder(
        builder: (context) {
          final style = role.style(context, selected);
          if (iconOnly) {
            final build = role._kind == _ActionKind.icon
                ? IconButton.new
                : IconButton.filledTonal;
            return build(
              icon: icon!,
              onPressed: onPressed,
              tooltip: tooltip,
              style: style,
              padding: padding,
              constraints: constraints,
            );
          }
          return _labelAction(role._kind, child!, icon, onPressed, style);
        },
      ),
    );
  }

  static Widget _labelAction(
    _ActionKind kind,
    Widget label,
    Widget? icon,
    VoidCallback? onPressed,
    ButtonStyle? style,
  ) {
    if (icon != null || kind == _ActionKind.tonal) {
      final build = switch (kind) {
        _ActionKind.text => TextButton.icon,
        _ActionKind.outlined => OutlinedButton.icon,
        _ActionKind.tonal => FilledButton.tonalIcon,
        _ => FilledButton.icon,
      };
      return build(
        label: label,
        icon: icon,
        onPressed: onPressed,
        style: style,
      );
    }
    final build = switch (kind) {
      _ActionKind.text => TextButton.new,
      _ActionKind.outlined => OutlinedButton.new,
      _ => FilledButton.new,
    };
    return build(child: label, onPressed: onPressed, style: style);
  }

  factory BaseButton.rangeSelector({
    required String firstLabel,
    required String secondLabel,
    required bool secondSelected,
    required ValueChanged<bool> onChanged,
  }) => BaseButton.segmented<bool>(
    values: const [false, true],
    selected: secondSelected,
    labelOf: (value) => value ? secondLabel : firstLabel,
    onSelected: onChanged,
    compact: true,
  );

  static BaseButton segmented<T>({
    required List<T> values,
    required T selected,
    required String Function(T) labelOf,
    required ValueChanged<T>? onSelected,
    bool compact = false,
    bool raised = false,
  }) {
    final index = values.indexOf(selected);
    final track = DecoratedBox(
      decoration: BoxDecoration(
        color: raised ? BaseColor.reportSegment : BaseColor.chartSwitchBg,
        borderRadius: BorderRadius.circular(raised ? 14 : 13),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Stack(
          children: [
            if (index >= 0)
              Positioned.fill(
                top: raised ? 0 : 4,
                bottom: raised ? 0 : 4,
                child: _segmentIndicator(index, values.length, raised),
              ),
            Row(
              children: [
                for (final value in values)
                  _segmentOption(
                    labelOf(value),
                    value == selected,
                    onSelected == null ? null : () => onSelected(value),
                    raised,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
    return BaseButton._material(compact ? IntrinsicWidth(child: track) : track);
  }

  /// White pill of the Manager V2 bars, burgundy fill elsewhere.
  static BoxDecoration _segmentFace(bool raised) => BoxDecoration(
    color: raised ? BaseColor.white : BaseColor.chartActiveBar,
    borderRadius: BorderRadius.circular(raised ? 12 : 10),
    boxShadow: [
      if (raised)
        const BoxShadow(
          color: BaseColor.tetCardShadow,
          blurRadius: 4,
          offset: Offset(0, 1),
        ),
    ],
  );

  static Widget _segmentIndicator(int index, int count, bool raised) => Builder(
    builder: (context) => AnimatedAlign(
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
        heightFactor: 1,
        child: DecoratedBox(decoration: _segmentFace(raised)),
      ),
    ),
  );

  static Color _segmentInk(bool selected, bool raised) {
    if (!selected) {
      return raised ? BaseColor.tetNavMuted : BaseColor.chartSwitchInactiveText;
    }
    return raised ? BaseColor.tetBurgundy : BaseColor.white;
  }

  static Widget _segmentOption(
    String label,
    bool selected,
    VoidCallback? onPressed,
    bool raised,
  ) => Expanded(
    child: BaseButton.decorated(
      selected: selected,
      onPressed: onPressed,
      height: BaseButtonSize.compact,
      targetHeight: BaseButtonSize.secondary,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Center(
        child: BaseFitText(
          label,
          alignment: Alignment.center,
          style: BaseTextStyles.button.copyWith(
            color: _segmentInk(selected, raised),
          ),
        ),
      ),
    ),
  );

  final Widget? child;
  final BaseButtonAppearance appearance;
  BoxDecoration? get decoration =>
      appearance.decoration(selected == true, height);
  final double targetHeight, targetWidth;
  final EdgeInsets padding;
  final bool? selected;
  final String? label;
  final VoidCallback? onPressed;
  final double height;
  final double? width;
  final IconData? trailingIcon;
  final _ButtonKind _kind;

  @override
  Widget build(BuildContext context) {
    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, height)),
    );
    return SizedBox(
      width: _kind == _ButtonKind.icon || _kind == _ButtonKind.decorated
          ? null
          : width,
      child: switch (_kind) {
        _ButtonKind.primary => FilledButton(
          onPressed: onPressed,
          style: style,
          child: _content(),
        ),
        _ButtonKind.secondary => OutlinedButton(
          onPressed: onPressed,
          style: style,
          child: _content(),
        ),
        _ButtonKind.text => TextButton(
          onPressed: onPressed,
          style: style,
          child: _content(),
        ),
        _ButtonKind.material => child!,
        _ButtonKind.decorated => _decorated(context),
        _ButtonKind.icon => _iconButton(),
      },
    );
  }

  Widget _iconButton() => IconButton(
    tooltip: label,
    onPressed: onPressed,
    constraints: BoxConstraints(minWidth: width ?? height, minHeight: height),
    style: ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(width ?? height, height)),
    ),
    icon: Icon(trailingIcon),
  );

  Widget _content() {
    final text = Text(label!, textAlign: TextAlign.center);
    final icon = trailingIcon;
    if (icon == null) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: BaseSpacing.space8,
      children: [
        Flexible(child: text),
        Icon(icon, size: BaseSize.icon16),
      ],
    );
  }

  Widget _face() => ConstrainedBox(
    constraints: BoxConstraints(minHeight: height),
    child: Ink(
      width: width,
      height: height < targetHeight ? height : null,
      decoration: decoration,
      padding: padding,
      child: IconTheme.merge(
        data: IconThemeData(color: appearance.foreground(selected == true)),
        child: Center(widthFactor: 1, heightFactor: 1, child: child!),
      ),
    ),
  );

  Widget _decorated(BuildContext context) {
    final horizontal = ((targetWidth - (width ?? targetWidth)) / 2)
        .clamp(0.0, double.infinity)
        .toDouble();
    final vertical = ((targetHeight - height) / 2)
        .clamp(0.0, double.infinity)
        .toDouble();
    return Semantics(
      button: true,
      enabled: onPressed != null,
      selected: selected,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          overlayColor: BaseButtonFeedback.focusOnly,
          splashFactory: NoSplash.splashFactory,
          borderRadius: decoration?.borderRadius?.resolve(
            Directionality.of(context),
          ),
          customBorder: decoration?.shape == BoxShape.circle
              ? const CircleBorder()
              : null,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontal,
              vertical: vertical,
            ),
            child: _face(),
          ),
        ),
      ),
    );
  }
}
