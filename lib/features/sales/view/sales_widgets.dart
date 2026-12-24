import 'package:mini_mart_flutter/base/navigation/base_bottom_navigation.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/base/button/base_primary_button.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

String saleMoney(int amount) =>
    '${ShiftCash.format(amount)} ${SalesStrings.currency}';
String salePrice(String amount) => saleMoney(ShiftCash.fromJson(amount));

TextStyle posText(
  double size, {
  Color color = BaseColor.loginInk,
  FontWeight weight = FontWeight.w400,
}) => TextStyle(
  fontFamily: StringValue.authFont,
  fontSize: size,
  color: color,
  fontWeight: weight,
  letterSpacing: 0,
  height: 1.35,
);
TextStyle posBold(double size, [Color color = BaseColor.loginInk]) =>
    posText(size, color: color, weight: FontWeight.bold);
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

Widget _scanTab(VoidCallback onTap) => DecoratedBox(
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    gradient: BaseColor.posGradient,
    border: Border.all(color: BaseColor.splashGold, width: 2),
    boxShadow: const [
      BoxShadow(color: Color(0x5C7A1226), blurRadius: 16, offset: Offset(0, 6)),
    ],
  ),
  child: IconButton(
    tooltip: SalesStrings.scan,
    onPressed: onTap,
    constraints: const BoxConstraints.tightFor(width: 50, height: 50),
    icon: posIcon('scan1', 24),
  ),
);

Widget _posTab(
  String icon,
  String label,
  bool active,
  bool floating,
  VoidCallback tap,
) => Expanded(
  child: Semantics(
    selected: active,
    child: InkWell(
      onTap: tap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: floating ? 3 : 0,
        children: [
          _tabIcon(icon, floating, active),
          BaseFitText(
            label,
            alignment: Alignment.center,
            style: posText(
              10,
              weight: active && floating ? FontWeight.bold : FontWeight.w400,
              color: active ? BaseColor.pos : BaseColor.posMuted,
            ),
          ),
          if (active) _indicator(floating),
        ],
      ),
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
      IconButton.filledTonal(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        style: IconButton.styleFrom(
          minimumSize: const Size.square(36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: BaseColor.posChip,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: onBack ?? () => Navigator.maybePop(context),
        icon: posIcon(trailing == null ? 'arrowleft' : 'backwhite', 18),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: posBold(16)),
            if (subtitle != null)
              Text(subtitle, style: posText(11, color: BaseColor.posMuted)),
          ],
        ),
      ),
      if (trailing != null) Center(child: trailing),
    ],
  ),
);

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
}) {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  final text = Text(
    label,
    textAlign: TextAlign.center,
    style: posBold(14, secondary ? BaseColor.pos : Colors.white),
  );
  if (secondary) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          shape: shape,
          minimumSize: const Size(0, 46),
          side: const BorderSide(color: Colors.orange),
        ),
        onPressed: action,
        child: text,
      ),
    );
  }
  return _primaryAction(action, shape, text);
}

Widget saleRow(String label, String value, {bool strong = false}) => Row(
  spacing: 10,
  children: [
    Expanded(
      flex: 3,
      child: Text(
        label,
        style: strong ? posBold(12) : posText(12, color: BaseColor.posMuted),
      ),
    ),
    Expanded(
      flex: 2,
      child: Text(
        value,
        textAlign: TextAlign.end,
        style: posBold(12, strong ? BaseColor.pos : BaseColor.loginInk),
      ),
    ),
  ],
);

Widget saleChip(String label, bool selected, {VoidCallback? onTap}) => Material(
  color: selected ? BaseColor.pos : BaseColor.posChip,
  borderRadius: BorderRadius.circular(20),
  child: InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(
        label,
        style: posText(
          10,
          weight: FontWeight.w600,
          color: selected ? Colors.white : BaseColor.loginLabel,
        ),
      ),
    ),
  ),
);

Widget saleQuantity(int quantity, VoidCallback add, VoidCallback? remove) =>
    Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (remove != null) ...[
          _quantityButton(false, remove),
          Text('$quantity', style: posBold(14)),
        ],
        _quantityButton(true, add),
      ],
    );

Widget _quantityButton(bool add, VoidCallback action) => IconButton(
  tooltip: add ? SalesStrings.plus : SalesStrings.minus,
  onPressed: action,
  padding: EdgeInsets.zero,
  constraints: const BoxConstraints.tightFor(width: 40, height: 40),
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

Widget _primaryAction(
  VoidCallback? action,
  OutlinedBorder shape,
  Widget text,
) => DecoratedBox(
  decoration: BoxDecoration(
    gradient: action == null ? null : BaseColor.posGradient,
    color: BaseColor.posMuted,
    borderRadius: BorderRadius.circular(14),
    boxShadow: const [
      BoxShadow(color: Color(0x40770F22), offset: Offset(0, 6), blurRadius: 12),
    ],
  ),
  child: FilledButton(
    style: FilledButton.styleFrom(
      shape: shape,
      minimumSize: const Size(double.infinity, 48),
      backgroundColor: Colors.transparent,
    ),
    onPressed: action,
    child: text,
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
          : BasePrimaryButton(
              label: label,
              onPressed: onPressed,
              trailingIcon: icon,
            ),
    ),
  );
}
