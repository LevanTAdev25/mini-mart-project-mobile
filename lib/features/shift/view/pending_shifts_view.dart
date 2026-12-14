import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';

const _amberSurface = Color(0xFFFFF0D6);
const _amberText = Color(0xFF704A14);
const _greenText = Color(0xFF355224);

List<Widget> buildPendingShifts(
  BuildContext context,
  List<PendingShift>? shifts,
  ValueChanged<PendingShift> onReview,
) {
  return [
    _heading(
      context,
      StringValue.shiftPendingTitle,
      StringValue.shiftPendingDescription,
    ),
    if (shifts != null && shifts.isEmpty) _emptyState(context),
    if (shifts != null && shifts.isNotEmpty) ...[
      _sectionTitle(
        context,
        '${shifts.length} ${StringValue.shiftPendingCount}',
      ),
      for (final shift in shifts)
        _pendingRow(context, shift, () => onReview(shift)),
    ],
  ];
}

List<Widget> buildPendingDetail(BuildContext context, PendingShift shift) {
  return [
    _heading(
      context,
      '${StringValue.shiftReview} ${shiftNumber(shift.id)}',
      '${StringValue.employeeCashier}: ${_cashier(shift)}',
    ),
    shiftReconciliationCard(
      context,
      shift.cash,
      badge: _badge(
        context,
        StringValue.shiftPendingStatus,
        _amberSurface,
        _amberText,
      ),
    ),
    _messageCard(
      context,
      StringValue.shiftApprovalNote,
      shift.note,
      footnote: '${StringValue.shiftClosedAt} ${shiftTime(shift.closedAt)}',
    ),
    _messageCard(
      context,
      StringValue.shiftApprovalConfirm,
      StringValue.shiftApprovePrompt,
      background: BaseColor.lavender,
      foreground: BaseColor.primary,
    ),
  ];
}

List<Widget> buildApprovedShift(BuildContext context, PendingShift shift) {
  return [
    _heading(
      context,
      '${StringValue.shiftApproved} ${shiftNumber(shift.id)}',
      StringValue.shiftApprovedDescription,
    ),
    shiftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: BaseSpacing.space8,
        children: [
          _badge(
            context,
            StringValue.shiftApprovedStatus,
            BaseColor.lime,
            _greenText,
          ),
          _summaryRow(context, StringValue.shiftIdLabel, shiftNumber(shift.id)),
          _summaryRow(context, StringValue.employeeCashier, _cashier(shift)),
          shiftCashRow(context, StringValue.shiftVariance, shift.cash.variance),
        ],
      ),
    ),
  ];
}

List<Widget> buildPendingConflict(BuildContext context) {
  return [
    _heading(
      context,
      StringValue.shiftPendingChanged,
      StringValue.shiftPendingChangedDescription,
    ),
    _messageCard(
      context,
      StringValue.shiftReloadPendingTitle,
      StringValue.shiftReloadPendingDescription,
      background: _amberSurface,
      foreground: _amberText,
    ),
  ];
}

Widget _pendingRow(
  BuildContext context,
  PendingShift shift,
  VoidCallback onTap,
) {
  final cash = shift.cash;
  final direction = cash.variance < 0
      ? StringValue.shiftShortLabel
      : StringValue.shiftOverLabel;
  final radius = BorderRadius.circular(BaseSize.radius13);
  return Material(
    color: BaseColor.surface,
    shape: RoundedRectangleBorder(
      borderRadius: radius,
      side: const BorderSide(color: BaseColor.outline),
    ),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      title: _sectionTitle(
        context,
        '${shiftCode(shift.id)} · ${_cashier(shift)}',
      ),
      subtitle: Text(
        '${shiftTime(shift.closedAt)} · $direction ${shiftMoney(cash.variance.abs())}',
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: BaseColor.muted),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: BaseColor.primary,
      ),
      onTap: onTap,
    ),
  );
}

Widget _emptyState(BuildContext context) => shiftCard(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: BaseSpacing.space8,
    children: [
      _badge(
        context,
        '0 ${StringValue.shiftPendingCount.toUpperCase()}',
        BaseColor.lavender,
        BaseColor.primary,
      ),
      _sectionTitle(context, StringValue.shiftPendingEmpty),
      const Text(StringValue.shiftPendingEmptyDescription),
    ],
  ),
);

Widget _messageCard(
  BuildContext context,
  String title,
  String body, {
  String? footnote,
  Color background = BaseColor.surface,
  Color? foreground,
}) {
  final text = Theme.of(context).textTheme;
  return shiftCard(
    color: background,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BaseSpacing.space6,
      children: [
        _sectionTitle(context, title, color: foreground),
        Text(
          body,
          style: text.bodyMedium?.copyWith(
            color: foreground ?? BaseColor.muted,
          ),
        ),
        if (footnote != null)
          Text(
            footnote,
            style: text.bodySmall?.copyWith(color: BaseColor.muted),
          ),
      ],
    ),
  );
}

Widget _summaryRow(BuildContext context, String label, String value) {
  final text = Theme.of(context).textTheme.bodyMedium;
  return Row(
    children: [
      Expanded(
        child: Text(label, style: text?.copyWith(color: BaseColor.muted)),
      ),
      const SizedBox(width: BaseSpacing.space8),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: text?.copyWith(
            color: BaseColor.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ],
  );
}

Widget _badge(
  BuildContext context,
  String label,
  Color background,
  Color foreground,
) {
  return DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(BaseSize.radius11),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: BaseSpacing.space8,
        vertical: BaseSpacing.space4,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}

Widget _heading(BuildContext context, String title, String description) =>
    shiftHeading(
      context,
      StringValue.employeeManager.toUpperCase(),
      title,
      description,
    );

Widget _sectionTitle(BuildContext context, String title, {Color? color}) =>
    Text(
      title,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        color: color ?? BaseColor.ink,
        fontWeight: FontWeight.w800,
      ),
    );

String _cashier(PendingShift shift) {
  if (shift.cashierUsername case final username?) return username;
  if (shift.cashierId case final id?) return shiftNumber(id);
  return StringValue.shiftUnknownCashier;
}
