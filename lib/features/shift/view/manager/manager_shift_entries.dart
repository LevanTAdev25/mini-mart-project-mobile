import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/manager_shift_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_history_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_history.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_force_close_page.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_detail_page.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_widgets.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';

/// Error, empty, loading and "load more" states under a shift list.
List<Widget> managerHistoryFooter(ShiftHistoryController history) {
  final error = history.error.value;
  final more = history.hasMore.value;
  if (history.loading) return const [ManagerShiftSkeleton()];
  if (error != null) {
    return [
      ManagerShiftMessage(error),
      ManagerPrimaryButton(
        label: StringValue.dashboardRetry,
        onPressed: more ? history.loadMore : history.reload,
      ),
    ];
  }
  if (more) {
    return [
      ManagerSecondaryButton(
        label: StringValue.shiftHistoryLoadMore,
        onPressed: history.loadMore,
      ),
    ];
  }
  if (history.rows.isEmpty) {
    return const [ManagerShiftMessage(StringValue.shiftHistoryEmpty)];
  }
  return const [];
}

String _name(ShiftHistoryEntry entry) =>
    entry.cashier ?? StringValue.shiftUnknownCashier;

class ManagerOpenShifts extends StatelessWidget {
  const ManagerOpenShifts({super.key, required this.history});

  final ShiftHistoryController history;

  @override
  Widget build(BuildContext context) => Obx(() {
    final rows = history.rows.toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space12,
      children: [
        for (final entry in rows) _shift(context, entry),
        ...managerHistoryFooter(history),
      ],
    );
  });

  Widget _shift(BuildContext context, ShiftHistoryEntry entry) =>
      ManagerShiftCard(
        children: [
          ManagerPersonHeader(
            name: _name(entry),
            subtitle:
                '${StringValue.shiftCode} ${shiftNumber(entry.id)} · '
                '${StringValue.shiftOpenedAt} ${shiftHour(entry.openedAt)}',
            badge: const ManagerStatusBadge(
              ManagerShiftStrings.open,
              tone: ManagerTone.success,
            ),
          ),
          const Divider(height: 1, color: BaseColor.tetGoldBorder),
          if (entry.expected case final expected?)
            ManagerInfoRow(
              ManagerShiftStrings.expectedCash,
              shiftMoney(expected),
              emphasized: true,
            ),
          ManagerInfoRow(
            StringValue.shiftOpeningCash,
            shiftMoney(entry.openingCash),
          ),
          _forceButton(context, entry),
        ],
      );

  Widget _forceButton(BuildContext context, ShiftHistoryEntry entry) =>
      ManagerDangerButton(
        label: ManagerShiftStrings.forceTitle,
        onPressed: () => Navigator.of(context, rootNavigator: true).push<void>(
          MaterialPageRoute(
            builder: (_) =>
                ManagerForceClosePage(history: history, entry: entry),
          ),
        ),
      );
}

class ManagerClosedShifts extends StatelessWidget {
  const ManagerClosedShifts({super.key, required this.history});

  final ShiftHistoryController history;

  @override
  Widget build(BuildContext context) => Obx(() {
    final months = <String, List<ShiftHistoryEntry>>{};
    for (final entry in history.rows) {
      months.putIfAbsent(shiftMonth(entry.openedAt), () => []).add(entry);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space12,
      children: [
        for (final month in months.entries) ...[
          Text(month.key, style: BaseTextStyles.sectionTitle),
          ManagerShiftRows(history: history, entries: month.value),
        ],
        ...managerHistoryFooter(history),
        const ManagerNoticeBanner(message: ManagerShiftStrings.closedNotice),
      ],
    );
  });
}

/// One card holding a tappable row per shift.
class ManagerShiftRows extends StatelessWidget {
  const ManagerShiftRows({
    super.key,
    required this.history,
    required this.entries,
  });

  final ShiftHistoryController history;
  final List<ShiftHistoryEntry> entries;

  @override
  Widget build(BuildContext context) => ManagerProductCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Column(
      children: [
        for (final (index, entry) in entries.indexed) ...[
          if (index > 0)
            const Divider(height: 1, color: BaseColor.tetGoldBorder),
          _row(context, entry),
        ],
      ],
    ),
  );

  Widget _row(BuildContext context, ShiftHistoryEntry entry) => InkWell(
    onTap: () => Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => ManagerShiftDetailPage(history: history, entry: entry),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: BaseSpacing.space12),
      child: Row(
        spacing: BaseSpacing.space12,
        children: [
          _icon(entry.status),
          Expanded(child: _summary(entry)),
          const Icon(Icons.chevron_right_rounded, color: BaseColor.tetMuted),
        ],
      ),
    ),
  );

  Widget _icon(ShiftHistoryStatus status) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: BaseColor.tetCreamSurface,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(
      switch (status) {
        ShiftHistoryStatus.open => Icons.schedule,
        ShiftHistoryStatus.pendingApproval => Icons.wallet_outlined,
        ShiftHistoryStatus.closed => Icons.check_circle_outline,
      },
      size: 20,
      color: status == ShiftHistoryStatus.pendingApproval
          ? BaseColor.tetAmberIcon
          : BaseColor.posGreen,
    ),
  );

  Widget _summary(ShiftHistoryEntry entry) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '${shiftNumber(entry.id)} · ${_name(entry)}',
        style: BaseTextStyles.itemTitle,
      ),
      Text(_period(entry), style: BaseTextStyles.caption),
      if (entry.variance case final variance?)
        Text(
          variance == 0
              ? ManagerShiftStrings.balanced
              : '${ManagerShiftStrings.difference} ${signedMoney(variance)}',
          style: BaseTextStyles.caption.copyWith(
            color: varianceColor(variance),
          ),
        ),
    ],
  );

  String _period(ShiftHistoryEntry entry) {
    final start = '${shiftDay(entry.openedAt)} · ${shiftHour(entry.openedAt)}';
    final end = entry.closedAt;
    return end == null ? start : '$start – ${shiftHour(end)}';
  }
}
