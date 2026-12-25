import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

List<Widget> buildShiftResult(
  BuildContext context,
  int id,
  ShiftReconciliation cash,
  String note, {
  bool cashier = false,
}) {
  final cashierSuccess = cashier && cash.isBalanced;
  return [
    if (cash.isBalanced)
      _balancedCard(context, id, cashier)
    else ...[
      shiftHeading(
        context,
        shiftCode(id).toUpperCase(),
        StringValue.shiftAwaitingApproval,
        StringValue.shiftAwaitingDescription,
      ),
      _varianceCard(context, cash.variance),
    ],
    shiftReconciliationCard(context, cash, cashierSuccess: cashierSuccess),
    if (cash.isBalanced)
      shiftInfo(
        StringValue.shiftCashOnly,
        color: cashierSuccess ? BaseColor.tetCreamTileSurface : BaseColor.lime,
        iconColor: cashierSuccess ? BaseColor.tetBurgundy : BaseColor.primary,
      )
    else
      shiftNoteCard(context, note),
  ];
}

Widget _balancedCard(BuildContext context, int id, bool cashier) {
  final text = Theme.of(context).textTheme;
  final accent = cashier ? BaseColor.tetBurgundy : BaseColor.primary;
  final title = cashier
      ? CashierStrings.closedSuccessfully
      : StringValue.shiftBalanced;
  return shiftCard(
    color: cashier ? BaseColor.tetCreamTileSurface : BaseColor.lavender,
    child: Column(
      children: [
        _successIcon(accent, cashier),
        const SizedBox(height: BaseSpacing.space8),
        Text(
          '${shiftCode(id).toUpperCase()} / ${StringValue.shiftClosed}',
          style: text.labelSmall?.copyWith(color: accent),
        ),
        Text(
          title,
          style: BaseTextStyles.screenTitle,
          textAlign: TextAlign.center,
        ),
        Text(
          StringValue.shiftBalancedDescription,
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(color: BaseColor.muted),
        ),
      ],
    ),
  );
}

Widget _successIcon(Color accent, bool cashier) => DecoratedBox(
  decoration: BoxDecoration(
    color: accent,
    shape: cashier ? BoxShape.circle : BoxShape.rectangle,
    borderRadius: cashier ? null : BorderRadius.circular(BaseSize.radius18),
  ),
  child: const Padding(
    padding: EdgeInsets.all(BaseSpacing.space16),
    child: Icon(Icons.check_rounded, color: BaseColor.white),
  ),
);

Widget _varianceCard(BuildContext context, int variance) {
  return shiftCard(
    color: BaseColor.deepPurple,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          StringValue.shiftCashVariance,
          style: TextStyle(color: BaseColor.lime, fontWeight: FontWeight.w700),
        ),
        Text(
          shiftMoney(variance),
          style: BaseTextStyles.screenTitle.copyWith(color: BaseColor.white),
        ),
        Text(
          variance < 0 ? StringValue.shiftCashShort : StringValue.shiftCashOver,
          style: const TextStyle(color: BaseColor.white),
        ),
      ],
    ),
  );
}

Widget shiftReconciliationCard(
  BuildContext context,
  ShiftReconciliation cash, {
  Widget? badge,
  bool cashierSuccess = false,
}) {
  final balancedColor = cashierSuccess ? BaseColor.posGreen : BaseColor.primary;
  return shiftCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (badge case final content?) ...[
          Align(alignment: Alignment.centerLeft, child: content),
          const SizedBox(height: BaseSpacing.space8),
        ],
        _sectionTitle(context, StringValue.shiftReconcile),
        const SizedBox(height: BaseSpacing.space8),
        shiftCashRow(context, StringValue.shiftExpectedCash, cash.expected),
        const SizedBox(height: BaseSpacing.space4),
        shiftCashRow(context, StringValue.shiftActualCash, cash.actual),
        const Divider(color: BaseColor.outline),
        shiftCashRow(
          context,
          StringValue.shiftVariance,
          cash.variance,
          amountColor: cash.isBalanced ? balancedColor : BaseColor.ink,
        ),
      ],
    ),
  );
}

Widget shiftNoteCard(BuildContext context, String note) {
  return shiftCard(
    color: BaseColor.peach,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_sectionTitle(context, StringValue.shiftNoteSent), Text(note)],
    ),
  );
}

Widget _sectionTitle(BuildContext context, String title) =>
    Text(title, style: BaseTextStyles.sectionTitle);

Widget shiftCashRow(
  BuildContext context,
  String label,
  int amount, {
  Color amountColor = BaseColor.ink,
}) {
  final style = Theme.of(context).textTheme.bodyMedium;
  return Row(
    children: [
      Expanded(
        child: Text(label, style: style?.copyWith(color: BaseColor.muted)),
      ),
      const SizedBox(width: BaseSpacing.space8),
      Flexible(
        child: Text(
          shiftMoney(amount),
          textAlign: TextAlign.end,
          style: BaseTextStyles.itemTitle.copyWith(color: amountColor),
        ),
      ),
    ],
  );
}

Widget shiftCard({required Widget child, Color color = BaseColor.surface}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(BaseSpacing.space14),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(BaseSize.radius18),
      border: color == BaseColor.surface
          ? Border.all(color: BaseColor.outline)
          : null,
    ),
    child: child,
  );
}

Widget shiftInfo(
  String message, {
  Color color = BaseColor.lavender,
  IconData icon = Icons.info_outline_rounded,
  Color iconColor = BaseColor.primary,
}) {
  return shiftCard(
    color: color,
    child: Row(
      children: [
        Icon(icon, size: BaseSize.icon17, color: iconColor),
        const SizedBox(width: BaseSpacing.space8),
        Expanded(child: Text(message)),
      ],
    ),
  );
}

Widget shiftHeading(
  BuildContext context,
  String eyebrow,
  String title,
  String description,
) {
  final text = Theme.of(context).textTheme;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow,
        style: BaseTextStyles.button.copyWith(color: BaseColor.primary),
      ),
      Text(title, style: BaseTextStyles.screenTitle),
      const SizedBox(height: BaseSpacing.space2),
      Text(
        description,
        style: text.bodyMedium?.copyWith(color: BaseColor.muted),
      ),
    ],
  );
}

String shiftMoney(int amount) =>
    '${ShiftCash.format(amount)} ${StringValue.shiftCurrency}';

String shiftCode(int id) => '${StringValue.shiftCode} ${shiftNumber(id)}';

String shiftNumber(int id) => '#${id.toString().padLeft(2, '0')}';

String shiftTime(DateTime instant) {
  final date = instant.toUtc().add(const Duration(hours: 7));
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(date.hour)}:${two(date.minute)} · '
      '${two(date.day)}/${two(date.month)}/${date.year}';
}
