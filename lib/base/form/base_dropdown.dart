import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';

/// A form field whose options open as a white card below the field.
class BaseDropdown<T> extends FormField<T> {
  BaseDropdown({
    super.key,
    required Map<T, String> options,
    required T value,
    required ValueChanged<T>? onChanged,
    String? label,
    super.validator,
  }) : super(
         initialValue: value,
         builder: (state) => _DropdownView<T>(
           options: options,
           selected: state.value as T,
           label: label,
           errorText: state.errorText,
           onSelected: onChanged == null
               ? null
               : (next) {
                   state.didChange(next);
                   onChanged(next);
                 },
         ),
       );
}

class _DropdownView<T> extends StatelessWidget {
  const _DropdownView({
    required this.options,
    required this.selected,
    required this.onSelected,
    this.label,
    this.errorText,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T>? onSelected;
  final String? label;
  final String? errorText;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => MenuAnchor(
      crossAxisUnconstrained: false,
      alignmentOffset: const Offset(0, BaseSpacing.space4),
      style: _menuStyle(constraints.maxWidth),
      menuChildren: [
        for (final option in options.entries)
          _item(option, constraints.maxWidth),
      ],
      builder: (context, menu, _) => _field(menu),
    ),
  );

  MenuStyle _menuStyle(double width) => MenuStyle(
    backgroundColor: const WidgetStatePropertyAll(BaseColor.white),
    surfaceTintColor: const WidgetStatePropertyAll(BaseColor.transparent),
    elevation: const WidgetStatePropertyAll(6),
    minimumSize: WidgetStatePropertyAll(Size(width, 0)),
    maximumSize: WidgetStatePropertyAll(Size(width, 280)),
    padding: const WidgetStatePropertyAll(EdgeInsets.all(BaseSpacing.space6)),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: BaseColor.tetGoldBorder),
      ),
    ),
  );

  Widget _item(MapEntry<T, String> option, double width) {
    final active = option.key == selected;
    return MenuItemButton(
      onPressed: () => onSelected?.call(option.key),
      style: MenuItemButton.styleFrom(
        backgroundColor: active ? BaseColor.tetCreamSurface : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      trailingIcon: active
          ? const Icon(
              Icons.check_rounded,
              size: 18,
              color: BaseColor.tetBurgundy,
            )
          : null,
      child: SizedBox(
        width: (width - (active ? 80 : 52)).clamp(0, double.infinity),
        child: Text(
          option.value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: active
              ? BaseTextStyles.itemTitle.copyWith(color: BaseColor.tetBurgundy)
              : BaseTextStyles.body,
        ),
      ),
    );
  }

  Widget _field(MenuController menu) => BaseButton.decorated(
    onPressed: onSelected == null
        ? null
        : () => menu.isOpen ? menu.close() : menu.open(),
    height: 52,
    targetHeight: 52,
    child: InputDecorator(
      decoration: _decoration(menu.isOpen),
      child: Text(
        options[selected] ?? '',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: BaseTextStyles.body,
      ),
    ),
  );

  InputDecoration _decoration(bool open) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: open ? BaseColor.tetBurgundy : BaseColor.tetGoldBorder,
      ),
    );
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      errorText: errorText,
      isDense: true,
      filled: true,
      fillColor: BaseColor.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: border,
      enabledBorder: border,
      suffixIconConstraints: const BoxConstraints(minWidth: 40),
      suffixIcon: Icon(
        open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
        color: BaseColor.tetBurgundy,
      ),
    );
  }
}
