import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/button/base_primary_button.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_history_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_history.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';

class ShiftHistoryPage extends BaseGetWidget<ShiftHistoryController> {
  const ShiftHistoryPage({super.key});

  @override
  Widget buildWidgets() => BaseWidget(
    appBar: BaseAppBar(
      title: StringValue.shiftHistoryTitle,
      showLogo: false,
      showAccountMenu: false,
      backgroundColor: BaseColor.canvas,
    ),
    backgroundColor: BaseColor.canvas,
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: BaseSize.contentMaxWidth),
        child: Obx(_list),
      ),
    ),
  );

  Widget _list() {
    final entries = controller.rows.toList(growable: false);
    final filters = _filters(controller.selectedStatus.value);
    final footer = _listFooter(entries.isEmpty);
    return RefreshIndicator(
      onRefresh: controller.reload,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: BaseSpacing.employeeAccountBody,
        itemCount: entries.length + 2,
        separatorBuilder: (_, _) => const SizedBox(height: BaseSpacing.space12),
        itemBuilder: (context, index) {
          if (index == 0) return filters;
          if (index > entries.length) return footer;
          return _entryCard(context, entries[index - 1]);
        },
      ),
    );
  }

  Widget _filters(ShiftHistoryStatus? selected) {
    return Wrap(
      spacing: BaseSpacing.space8,
      runSpacing: BaseSpacing.space4,
      children: [
        for (final status in [null, ...ShiftHistoryStatus.values])
          ChoiceChip(
            label: Text(_statusLabel(status)),
            selected: selected == status,
            showCheckmark: false,
            selectedColor: BaseColor.lavender,
            onSelected: (_) => controller.filterBy(status),
          ),
      ],
    );
  }

  Widget _listFooter(bool empty) {
    if (controller.loading) {
      return Center(child: BaseWidget.buildLoading());
    }
    if (controller.error.value case final message?) {
      return Column(
        spacing: BaseSpacing.space12,
        children: [
          shiftInfo(message, color: BaseColor.pink, icon: Icons.error_outline),
          BasePrimaryButton(
            label: StringValue.dashboardRetry,
            onPressed: controller.hasMore.value
                ? controller.loadMore
                : controller.reload,
          ),
        ],
      );
    }
    if (empty && !controller.hasMore.value) {
      return shiftInfo(StringValue.shiftHistoryEmpty);
    }
    if (controller.hasMore.value) {
      return BasePrimaryButton(
        label: StringValue.shiftHistoryLoadMore,
        onPressed: controller.loadMore,
      );
    }
    return const SizedBox.shrink();
  }

  Widget _entryCard(BuildContext context, ShiftHistoryEntry entry) {
    final text = Theme.of(context).textTheme;
    return Card(
      key: ValueKey(entry.id),
      margin: EdgeInsets.zero,
      elevation: 0,
      color: BaseColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BaseSize.radius13),
        side: const BorderSide(color: BaseColor.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey(entry.id),
        title: Text(
          shiftCode(entry.id),
          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '${_statusLabel(entry.status)} · ${shiftTime(entry.openedAt)}',
          style: text.bodySmall?.copyWith(color: BaseColor.muted),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          BaseSpacing.space16,
          0,
          BaseSpacing.space16,
          BaseSpacing.space16,
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: _entryDetails(context, entry),
      ),
    );
  }

  List<Widget> _entryDetails(BuildContext context, ShiftHistoryEntry entry) {
    return [
      Text('${StringValue.shiftOpenedAt} ${shiftTime(entry.openedAt)}'),
      if (entry.closedAt case final closedAt?)
        Text('${StringValue.shiftClosedAt} ${shiftTime(closedAt)}'),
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
