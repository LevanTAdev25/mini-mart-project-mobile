import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/base/widget/base_empty_state.dart';
import 'package:mini_mart_flutter/base/widget/base_date_section.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_bottom_sheet.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_history_view.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_history_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_history.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_current_card.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';

class ShiftHistoryPage extends BaseGetWidget<ShiftHistoryController> {
  const ShiftHistoryPage({super.key});

  @override
  RefreshCallback? get networkRefresh => controller.refreshHistory;

  @override
  Widget buildWidgets() => Builder(
    builder: (context) {
      if (shiftAccess == DashboardAccess.manager) {
        return buildLoadingOverlay(
          () => ManagerShiftHistoryView(controller: controller),
        );
      }
      return saleLayout(
        context,
        title: controller.isCashier
            ? CashierStrings.history
            : StringValue.shiftHistoryTitle,
        subtitle: controller.isCashier ? CashierStrings.historyHint : null,
        body: Obx(_list),
      );
    },
  );

  Widget _list() {
    final entries = controller.rows.toList(growable: false);
    final grouped = controller.isCashier
        ? groupByVietnamDay(entries, (entry) => entry.openedAt)
        : null;
    final more = controller.hasMore.value;
    final header = _listHeader();
    final footer = _listFooter(entries.isEmpty);
    return RefreshIndicator(
      color: BaseColor.tetBurgundy,
      onRefresh: controller.reload,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: BaseSpacing.employeeAccountBody,
        itemCount: entries.length + 2,
        separatorBuilder: (_, _) => const SizedBox(height: BaseSpacing.space12),
        itemBuilder: (context, index) {
          if (index == 0) return header;
          if (index > entries.length) return footer;
          if (grouped == null) return _entryCard(context, entries[index - 1]);
          final row = grouped[index - 1];
          final card = _entryCard(context, row.item);
          final count = row.count;
          if (count == null) return card;
          return BaseDateSection(
            day: row.day,
            count: CashierStrings.shiftsCount(count),
            partial: more && row.day == grouped.last.day,
            child: card,
          );
        },
      ),
    );
  }

  Widget _listHeader() {
    final filters = _filters(controller.selectedStatus.value);
    final hero = _current();
    if (hero == null) return filters;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [hero, filters],
    );
  }

  Widget? _current() {
    if (controller.currentFailed.value) return _currentError();
    final shift = controller.current.value;
    if (shift == null) return null;
    return buildShiftCurrentCard(shift);
  }

  Widget _currentError() => BaseNotice(
    StringValue.dashboardShiftError,
    retry: controller.loadCurrent,
    cashier: controller.isCashier,
  );

  Widget _filters(ShiftHistoryStatus? selected) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: BaseSpacing.space4,
    children: [
      if (controller.employees != null) _employees(),
      if (controller.isCashier)
        Wrap(
          spacing: BaseSpacing.space8,
          runSpacing: BaseSpacing.space4,
          children: [
            for (final status in [null, ...ShiftHistoryStatus.values])
              saleChip(
                _statusLabel(status),
                selected == status,
                onTap: () => controller.filterBy(status),
              ),
          ],
        )
      else
        BaseButton.segmented<ShiftHistoryStatus?>(
          values: [null, ...ShiftHistoryStatus.values],
          selected: selected,
          labelOf: _statusLabel,
          onSelected: controller.filterBy,
        ),
    ],
  );

  Widget _employees() {
    if (controller.staffFailed.value) {
      return BaseButton.action(
        role: BaseButtonRole.text,
        onPressed: controller.loadStaff,
        child: const Text(StringValue.staffLoadFailed),
      );
    }
    return DropdownButton<int>(
      isExpanded: true,
      value: controller.cashierId.value ?? 0,
      items: [
        const DropdownMenuItem(value: 0, child: Text(StringValue.allEmployees)),
        for (final user in controller.staff.entries)
          DropdownMenuItem(value: user.key, child: Text(user.value)),
      ],
      onChanged: (id) {
        controller.cashierId.value = id == 0 ? null : id;
        controller.reload();
      },
    );
  }

  Future<void> _forceClose(
    BuildContext context,
    ShiftHistoryEntry entry,
  ) async {
    var cash = '';
    var note = '';
    final form = GlobalKey<FormState>();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        icon: const Icon(
          Icons.lock_clock_outlined,
          size: 32,
          color: BaseColor.tetBurgundy,
        ),
        title: Text('${StringValue.forceClose} · ${shiftCode(entry.id)}'),
        content: Form(
          key: form,
          child: _forceFields((v) => cash = v, (v) => note = v),
        ),
        actions: [
          BaseButton.action(
            role: BaseButtonRole.text,
            onPressed: () => Navigator.pop(dialog),
            child: const Text(StringValue.accountClose),
          ),
          BaseButton.action(
            role: BaseButtonRole.filled,
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(dialog, true);
            },
            child: const Text(StringValue.forceClose),
          ),
        ],
      ),
    );
    if (accepted == true && context.mounted) {
      await controller.forceClose(entry, cash, note);
    }
  }

  Widget _forceFields(
    ValueChanged<String> cash,
    ValueChanged<String> note,
  ) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      TextFormField(
        decoration: const InputDecoration(
          labelText: StringValue.shiftActualCash,
        ),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: cash,
        validator: (value) => ShiftCash.parseInput(value ?? '') == null
            ? StringValue.shiftInvalidCash
            : null,
      ),
      TextFormField(
        maxLength: 500,
        decoration: const InputDecoration(labelText: StringValue.forceReason),
        onChanged: note,
        validator: (value) =>
            (value?.trim().length ?? 0) < 3 ? StringValue.forceReason : null,
      ),
    ],
  );

  Widget _listFooter(bool empty) {
    if (controller.loading) {
      if (controller.isCashier) return saleSkeleton(rows: empty ? 4 : 1);
      return BaseSkeleton.rows(height: 76, count: empty ? 3 : 1);
    }
    if (controller.error.value case final message?) {
      return Column(
        spacing: BaseSpacing.space12,
        children: [
          shiftInfo(
            message,
            color: controller.isCashier ? BaseColor.returnFill : BaseColor.pink,
            icon: Icons.error_outline,
            iconColor: controller.isCashier
                ? BaseColor.returnText
                : BaseColor.primary,
          ),
          BaseButton(
            width: double.infinity,
            label: StringValue.dashboardRetry,
            onPressed: controller.hasMore.value
                ? controller.loadMore
                : controller.reload,
          ),
        ],
      );
    }
    return _listEnd(empty);
  }

  Widget _listEnd(bool empty) {
    if (empty && !controller.hasMore.value) {
      if (!controller.isCashier) {
        return shiftInfo(StringValue.shiftHistoryEmpty);
      }
      return const BaseEmptyState(
        icon: Icons.event_busy_outlined,
        title: CashierStrings.noMatchingShifts,
        description: CashierStrings.noMatchingShiftsHint,
      );
    }
    if (controller.hasMore.value) {
      return BaseButton(
        width: double.infinity,
        label: StringValue.shiftHistoryLoadMore,
        onPressed: controller.loadMore,
      );
    }
    return const SizedBox.shrink();
  }

  Widget _entryCard(BuildContext context, ShiftHistoryEntry entry) {
    final color = switch (entry.status) {
      ShiftHistoryStatus.closed => BaseColor.posMint,
      ShiftHistoryStatus.open => BaseColor.posChip,
      ShiftHistoryStatus.pendingApproval => BaseColor.notice,
    };
    return Material(
      color: BaseColor.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: BaseColor.posLine),
      ),
      child: ExpansionTile(
        key: PageStorageKey(entry.id),
        shape: const Border(),
        title: Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(shiftCode(entry.id), style: BaseTextStyles.itemTitle),
            BaseBadge(_statusLabel(entry.status), color: color),
          ],
        ),
        subtitle: _summary(entry),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: _entryDetails(context, entry),
      ),
    );
  }

  Widget _summary(ShiftHistoryEntry entry) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(shiftTime(entry.openedAt), style: BaseTextStyles.caption),
      if (entry.closedAt case final end?)
        Text(
          '${StringValue.shiftClosedAt} ${shiftTime(end)}',
          style: BaseTextStyles.caption,
        ),
      if (entry.variance case final delta?)
        Text(
          '${CashierStrings.variance}: ${shiftMoney(delta)}',
          style: BaseTextStyles.itemTitle.copyWith(
            color: delta == 0 ? BaseColor.posGreen : BaseColor.pos,
          ),
        ),
    ],
  );

  List<Widget> _entryDetails(BuildContext context, ShiftHistoryEntry entry) {
    return [
      Text('${StringValue.shiftOpenedAt} ${shiftTime(entry.openedAt)}'),
      for (final (label, value) in [
        (StringValue.employeeCashier, entry.cashier),
        (StringValue.closedBy, entry.closedBy),
        (StringValue.approvedBy, entry.approvedBy),
        (
          StringValue.approvedAt,
          entry.approvedAt == null ? null : shiftTime(entry.approvedAt!),
        ),
        (StringValue.approvalNote, entry.approvalNote),
      ])
        if (value != null) Text('$label · $value'),
      if (controller.employees != null &&
          entry.status == ShiftHistoryStatus.open)
        BaseButton.action(
          role: BaseButtonRole.outlined,
          onPressed: () => _forceClose(context, entry),
          child: const Text(StringValue.forceClose),
        ),
      const SizedBox(height: BaseSpacing.space8),
      shiftCashRow(context, StringValue.shiftOpeningCash, entry.openingCash),
      for (final (label, amount) in [
        (StringValue.shiftExpectedCash, entry.expected),
        (StringValue.shiftActualCash, entry.actual),
        (StringValue.shiftVariance, entry.variance),
      ])
        if (amount != null) shiftCashRow(context, label, amount),
      if (entry.note case final note? when note.trim().isNotEmpty) ...[
        const SizedBox(height: BaseSpacing.space8),
        shiftNoteCard(context, note),
      ],
    ];
  }

  String _statusLabel(ShiftHistoryStatus? status) => switch (status) {
    ShiftHistoryStatus.open => StringValue.shiftActiveStatus,
    ShiftHistoryStatus.closed => StringValue.shiftHistoryClosed,
    ShiftHistoryStatus.pendingApproval => StringValue.shiftHistoryPending,
    null => StringValue.shiftHistoryAll,
  };
}
