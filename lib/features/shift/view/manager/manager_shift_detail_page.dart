import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/manager_shift_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_history_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_history.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_force_close_page.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_widgets.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';

class ManagerShiftDetailPage extends StatelessWidget {
  const ManagerShiftDetailPage({
    super.key,
    required this.history,
    required this.entry,
  });

  final ShiftHistoryController history;
  final ShiftHistoryEntry entry;

  @override
  Widget build(BuildContext context) => ManagerProductScaffold(
    title: '${ManagerShiftStrings.detailTitle} ${shiftNumber(entry.id)}',
    children: [
      ManagerPersonHeader(
        name: entry.cashier ?? StringValue.shiftUnknownCashier,
        subtitle: '${shiftDate(entry.openedAt)} · ${shiftHour(entry.openedAt)}',
        badge: _badge(),
      ),
      _cash(),
      _people(),
      if (entry.note case final note? when note.trim().isNotEmpty)
        ManagerShiftMessage(note, title: ManagerShiftStrings.explanation),
      if (entry.status == ShiftHistoryStatus.open)
        ManagerDangerButton(
          label: ManagerShiftStrings.forceTitle,
          onPressed: () => Navigator.of(context).pushReplacement<void, void>(
            MaterialPageRoute(
              builder: (_) =>
                  ManagerForceClosePage(history: history, entry: entry),
            ),
          ),
        ),
    ],
  );

  Widget _badge() => switch (entry.status) {
    ShiftHistoryStatus.open => const ManagerStatusBadge(
      ManagerShiftStrings.open,
      tone: ManagerTone.success,
    ),
    ShiftHistoryStatus.pendingApproval => const ManagerStatusBadge(
      ManagerShiftStrings.pending,
      tone: ManagerTone.warning,
    ),
    ShiftHistoryStatus.closed => const ManagerStatusBadge(
      ManagerShiftStrings.closed,
    ),
  };

  Widget _cash() => ManagerShiftCard(
    children: [
      ManagerInfoRow(
        StringValue.shiftOpeningCash,
        shiftMoney(entry.openingCash),
      ),
      if (entry.expected case final value?)
        ManagerInfoRow(ManagerShiftStrings.expected, shiftMoney(value)),
      if (entry.actual case final value?)
        ManagerInfoRow(ManagerShiftStrings.counted, shiftMoney(value)),
      if (entry.variance case final value?) varianceRow(value),
    ],
  );

  Widget _people() => ManagerShiftCard(
    children: [
      for (final (label, value) in [
        (
          StringValue.shiftOpenedAt,
          '${shiftHour(entry.openedAt)} · ${shiftDate(entry.openedAt)}',
        ),
        (
          StringValue.shiftClosedAt,
          entry.closedAt == null ? null : shiftTime(entry.closedAt!),
        ),
        (StringValue.closedBy, entry.closedBy),
        (StringValue.approvedBy, entry.approvedBy),
        (
          StringValue.approvedAt,
          entry.approvedAt == null ? null : shiftTime(entry.approvedAt!),
        ),
        (StringValue.approvalNote, entry.approvalNote),
      ])
        if (value != null) ManagerInfoRow(label, value),
    ],
  );
}
