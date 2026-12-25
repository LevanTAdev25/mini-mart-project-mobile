import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/base/navigation/base_bottom_navigation.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

String saleMoney(int amount) =>
    '${ShiftCash.format(amount)} ${SalesStrings.currency}';
String salePrice(String amount) => saleMoney(ShiftCash.fromJson(amount));

Widget saleSkeleton({int rows = 1, double height = 68, bool icon = true}) {
  final placeholder = Column(
    mainAxisSize: MainAxisSize.min,
    spacing: BaseSpacing.space12,
    children: [
      for (var i = 0; i < rows; i++)
        SizedBox(
          height: height,
          child: Row(
            spacing: BaseSpacing.space12,
            children: [
              if (icon) BaseSkeleton.block(width: 36, height: 36),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    FractionallySizedBox(
                      widthFactor: .7,
                      child: BaseSkeleton.block(height: 14),
                    ),
                    FractionallySizedBox(
                      widthFactor: .45,
                      child: BaseSkeleton.block(height: 10),
                    ),
                  ],
                ),
              ),
              BaseSkeleton.block(width: 60, height: 16),
            ],
          ),
        ),
    ],
  );
  return BaseSkeleton(placeholder: placeholder, child: placeholder);
}

Widget posIcon(String name, [double size = 20]) => Image.asset(
  '${SalesStrings.icons}$name.png',
  width: size,
  height: size,
  excludeFromSemantics: true,
);

Widget saleLayout(
  BuildContext context, {
  required String title,
  required Widget body,
  String? subtitle,
  Widget? footer,
  Widget? trailing,
  VoidCallback? onBack,
}) {
  final theme = Theme.of(context);
  return Theme(
    data: _posTheme(theme),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: BaseColor.loginFill,
        image: DecorationImage(
          image: AssetImage(SalesStrings.bg),
          fit: BoxFit.cover,
        ),
      ),
      child: BaseWidget(
        backgroundColor: Colors.transparent,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                _header(context, title, subtitle, trailing, onBack),
                Expanded(child: body),
                if (footer != null &&
                    MediaQuery.viewInsetsOf(context).bottom == 0)
                  footer,
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

enum CashierTab { home, sales, scan, orders, profile }

Widget posNavigation(
  CashierTab selected,
  ValueChanged<CashierTab> onTap, {
  Widget? scanButton,
}) {
  final floating = scanButton == null;
  Widget tab(CashierTab item, String icon, String label) =>
      _posTab(icon, label, selected == item, floating, () => onTap(item));
  final bar = Container(
    margin: floating ? null : const EdgeInsets.fromLTRB(16, 6, 16, 16),
    padding: EdgeInsets.symmetric(vertical: 10, horizontal: floating ? 8 : 0),
    decoration: BoxDecoration(
      color: BaseColor.white,
      border: Border.all(
        color: floating ? BaseColor.tetGoldNavBorder : BaseColor.posLine,
      ),
      borderRadius: BorderRadius.circular(28),
      boxShadow: [
        floating
            ? const BoxShadow(
                color: BaseColor.tetNavShadow,
                blurRadius: 24,
                offset: Offset(0, 8),
              )
            : const BoxShadow(color: Color(0x200F296B), blurRadius: 18),
      ],
    ),
    child: Row(
      children: [
        tab(CashierTab.home, 'home', SalesStrings.home),
        tab(CashierTab.sales, 'cart', SalesStrings.title),
        scanButton ?? _scanTab(() => onTap(CashierTab.scan)),
        tab(CashierTab.orders, 'receipt', SalesStrings.orders),
        tab(CashierTab.profile, 'user', SalesStrings.profile),
      ],
    ),
  );
  return floating ? BaseBottomNavigation.floating(child: bar) : bar;
}

Widget _scanTab(VoidCallback onTap) => Tooltip(
  message: SalesStrings.scan,
  child: BaseButton.decorated(
    appearance: BaseButtonAppearance.scan,
    semanticLabel: SalesStrings.scan,
    onPressed: onTap,
    width: 50,
    height: 50,
    child: posIcon('scan1', 24),
  ),
);

Widget _posTab(
  String icon,
  String label,
  bool active,
  bool floating,
  VoidCallback tap,
) => Expanded(
  child: BaseButton.decorated(
    appearance: BaseButtonAppearance.nav,
    selected: active,
    height: BaseButtonSize.icon,
    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
    onPressed: tap,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: floating ? 3 : 0,
      children: [
        _tabIcon(icon, floating, active),
        BaseFitText(
          label,
          alignment: Alignment.center,
          style: BaseTextStyles.tabLabel(
            active,
          ).copyWith(color: BaseButtonAppearance.nav.foreground(active)),
        ),
        if (active) _indicator(floating),
      ],
    ),
  ),
);

Widget _tabIcon(String icon, bool floating, bool active) {
  if (!floating) return posIcon(icon, 22);
  return ColorFiltered(
    colorFilter: ColorFilter.mode(
      active ? BaseColor.pos : BaseColor.tetNavMuted,
      BlendMode.srcIn,
    ),
    child: posIcon(icon),
  );
}

Widget _indicator(bool floating) => Container(
  width: floating ? 14 : 18,
  height: floating ? 3 : 2,
  decoration: BoxDecoration(
    color: floating ? const Color(0xFFD97706) : Colors.orange,
    borderRadius: BorderRadius.circular(floating ? 2 : 0),
  ),
);

Widget _header(
  BuildContext context,
  String title,
  String? subtitle,
  Widget? trailing,
  VoidCallback? onBack,
) => Padding(
  padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
  child: Row(
    spacing: 12,
    children: [
      Tooltip(
        message: MaterialLocalizations.of(context).backButtonTooltip,
        child: BaseButton.decorated(
          appearance: BaseButtonAppearance.back,
          width: 38,
          height: 38,
          semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: onBack ?? () => Navigator.maybePop(context),
          child: posIcon(trailing == null ? 'arrowleft' : 'backwhite', 18),
        ),
      ),
      Expanded(child: _headerTitle(title, subtitle)),
      if (trailing != null) Center(child: trailing),
    ],
  ),
);

Widget _headerTitle(String title, String? subtitle) {
  final label = Text(title, style: BaseTextStyles.screenTitle);
  if (subtitle == null) return label;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      label,
      Text(subtitle, style: BaseTextStyles.caption),
    ],
  );
}

Widget salePanel(Widget child, {bool active = false, double padding = 16}) =>
    Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active ? BaseColor.pos : BaseColor.posLine,
          width: active ? 1.5 : 1,
        ),
      ),
      child: child,
    );

Widget saleAction(
  String label,
  VoidCallback? action, {
  bool secondary = false,
}) => BaseButton.decoratedLabel(
  appearance: secondary
      ? BaseButtonAppearance.cream
      : BaseButtonAppearance.flatPrimary,
  height: secondary ? BaseButtonSize.secondary : BaseButtonSize.primary,
  label: label,
  onPressed: action,
);

Widget saleRow(String label, String value, {bool strong = false}) => Row(
  spacing: 10,
  children: [
    Expanded(
      flex: 3,
      child: Text(
        label,
        style: strong ? BaseTextStyles.itemTitle : BaseTextStyles.body,
      ),
    ),
    Expanded(
      flex: 2,
      child: Text(
        value,
        textAlign: TextAlign.end,
        style: BaseTextStyles.itemTitle.copyWith(
          color: strong ? BaseColor.pos : BaseColor.tetInk,
        ),
      ),
    ),
  ],
);

Widget saleChip(String label, bool selected, {VoidCallback? onTap}) {
  if (onTap == null) {
    return BaseBadge(
      label,
      color: selected ? BaseColor.posMint : BaseColor.posChip,
    );
  }
  return BaseButton.decoratedLabel(
    appearance: BaseButtonAppearance.chip,
    selected: selected,
    height: BaseButtonSize.compact,
    onPressed: onTap,
    label: label,
  );
}

Widget saleQuantity(int quantity, VoidCallback add, VoidCallback? remove) =>
    Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (remove != null) ...[
          _quantityButton(false, remove),
          Text('$quantity', style: BaseTextStyles.itemTitle),
        ],
        _quantityButton(true, add),
      ],
    );

Widget _quantityButton(bool add, VoidCallback action) => BaseButton.action(
  role: BaseButtonRole.icon,
  tooltip: add ? SalesStrings.plus : SalesStrings.minus,
  onPressed: action,
  icon: Container(
    width: 26,
    height: 26,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: add ? BaseColor.pos : BaseColor.notice,
      borderRadius: BorderRadius.circular(8),
    ),
    child: posIcon(add ? 'plus' : 'minus', 14),
  ),
);

ThemeData _posTheme(ThemeData theme) => theme.copyWith(
  textTheme: theme.textTheme.apply(fontFamily: StringValue.authFont),
  colorScheme: theme.colorScheme.copyWith(primary: BaseColor.pos),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: BaseColor.loginFill,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    enabledBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: BaseColor.loginBorder),
      borderRadius: BorderRadius.circular(12),
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  ),
);

class SaleFooter extends StatelessWidget {
  const SaleFooter({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) => Material(
    color: BaseColor.surface,
    child: SafeArea(
      top: false,
      minimum: BaseSpacing.employeeAccountFooter,
      child: loading
          ? Center(heightFactor: 1, child: BaseWidget.buildLoading())
          : BaseButton(
              width: double.infinity,
              label: label,
              onPressed: onPressed,
              trailingIcon: icon,
            ),
    ),
  );
}
