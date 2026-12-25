import 'package:mini_mart_flutter/base/widget/base_network_refresh.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/responsive/base_responsive.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/manager_shift_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/employee_account/repository/employee_account_repository.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_controller.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_history_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_history.dart';
import 'package:mini_mart_flutter/features/shift/repository/shift_repository.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_approval_view.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_entries.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_widgets.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';

ShiftHistoryController createManagerHistory(ShiftHistoryStatus? status) {
  final controller = ShiftHistoryController(
    ShiftRepository(BaseApi().dio),
    employees: EmployeeAccountRepository(BaseApi().dio),
  );
  controller.selectedStatus.value = status;
  return controller..onStart();
}

enum _Filter { pending, open, closed }

/// "Ca & đơn": pending approvals, open shifts and closed shifts.
class ManagerShiftHubView extends StatefulWidget {
  const ManagerShiftHubView({
    super.key,
    required this.controller,
    required this.onBack,
    this.onOpenMine,
    this.onOpenInvoices,
  });

  final ShiftController controller;
  final VoidCallback onBack;
  final VoidCallback? onOpenMine;
  final VoidCallback? onOpenInvoices;

  @override
  State<ManagerShiftHubView> createState() => _ManagerShiftHubViewState();
}

class _ManagerShiftHubViewState extends State<ManagerShiftHubView> {
  _Filter _filter = _Filter.pending;
  ShiftHistoryController? _history;

  ShiftController get _shifts => widget.controller;

  @override
  void dispose() {
    _history?.onDelete();
    super.dispose();
  }

  void _select(_Filter filter) {
    if (filter == _filter) return;
    setState(() => _filter = filter);
    if (filter == _Filter.pending) {
      _shifts.showPending();
      return;
    }
    final status = filter == _Filter.open
        ? ShiftHistoryStatus.open
        : ShiftHistoryStatus.closed;
    final history = _history;
    if (history == null) {
      _history = createManagerHistory(status);
      return;
    }
    history.filterBy(status);
  }

  @override
  Widget build(BuildContext context) => BaseNetworkRefresh(
    controller: _shifts,
    refresh: _recover,
    busy: () => _history?.loading == true,
    child: _bodyWithStatus(context),
  );

  Widget _bodyWithStatus(BuildContext context) => Obx(() {
    _shifts.screen.value;
    return ManagerProductScaffold(
      title: ManagerShiftStrings.hubTitle,
      onBack: widget.onBack,
      onRefresh: _refresh,
      trailing: _staffButton(context),
      children: [_sections(), _filters(), ..._content(), _mine()],
    );
  });

  Future<void> _recover() async {
    if (_filter == _Filter.pending) return _shifts.refreshScreen();
    await _history?.refreshHistory();
  }

  Future<void> _refresh() async {
    if (_filter == _Filter.pending) {
      await _shifts.showPending();
      return;
    }
    final history = _history;
    if (history == null || history.loading) return;
    await history.reload();
  }

  // Narrow phones keep only the icon so the title is not cut off.
  Widget _staffButton(BuildContext context) => ManagerCatalogButton(
    label: ManagerShiftStrings.staff,
    icon: StringIcon.icUsers,
    iconOnly: BaseResponsive.isCompact(context),
    outlinedAction: true,
    onPressed: () => Get.toNamed<void>(AppPages.employeeAccount),
  );

  Widget _sections() => ManagerUnderlineTabs<bool>(
    values: const [true, false],
    selected: true,
    labelOf: (shifts) => shifts
        ? ManagerShiftStrings.shiftsTab
        : ManagerShiftStrings.invoicesTab,
    onSelected: (shifts) {
      if (shifts) return;
      final open = widget.onOpenInvoices;
      if (open != null) return open();
      Get.toNamed<void>(AppPages.invoices);
    },
  );

  Widget _filters() => ManagerTabBar<_Filter>(
    values: _Filter.values,
    selected: _filter,
    labelOf: (filter) => switch (filter) {
      _Filter.pending => ManagerShiftStrings.pending,
      _Filter.open => ManagerShiftStrings.open,
      _Filter.closed => ManagerShiftStrings.closed,
    },
    onSelected: _select,
  );

  Widget _mine() => ManagerSecondaryButton(
    label: ManagerShiftStrings.viewMine,
    onPressed: widget.onOpenMine ?? () => Get.toNamed<void>(AppPages.shifts),
  );

  List<Widget> _content() {
    if (_filter == _Filter.pending) return _pending();
    final history = _history!;
    if (_filter == _Filter.open) return [ManagerOpenShifts(history: history)];
    return [ManagerClosedShifts(history: history)];
  }

  List<Widget> _pending() {
    final rows = _shifts.pending;
    final error = _shifts.error.value;
    final loading = _shifts.isLoadingOverlay.value;
    if (loading) return const [ManagerShiftSkeleton()];
    if (error != null) {
      return [
        ManagerShiftMessage(error),
        ManagerSecondaryButton(
          label: StringValue.shiftReloadPending,
          onPressed: _shifts.showPending,
        ),
      ];
    }
    if (rows == null) return const [ManagerShiftSkeleton()];
    if (rows.isEmpty) {
      return const [ManagerShiftMessage(StringValue.shiftPendingEmpty)];
    }
    return [for (final shift in rows) _pendingCard(shift)];
  }

  Future<void> _openReview(PendingShift shift) async {
    _shifts.review(shift);
    if (_shifts.screen.value != ShiftScreen.pendingDetail) return;
    var overview = false;
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (route) => ManagerApprovalView(
          controller: _shifts,
          onLeave: () => Navigator.of(route).pop(),
          onOverview: () {
            overview = true;
            Navigator.of(route).pop();
          },
        ),
      ),
    );
    if (_shifts.isClosed) return;
    if (_shifts.screen.value != ShiftScreen.pending) _shifts.showPending();
    if (overview && mounted) widget.onBack();
  }

  Widget _pendingCard(PendingShift shift) {
    final own = _shifts.userId != null && shift.cashierId == _shifts.userId;
    final name = shift.cashierUsername ?? StringValue.shiftUnknownCashier;
    final short = shift.cash.variance < 0;
    return ManagerShiftCard(
      children: [
        Row(
          spacing: BaseSpacing.space8,
          children: [
            Expanded(
              child: Text(
                '${shiftNumber(shift.id)} · $name',
                style: BaseTextStyles.sectionTitle,
              ),
            ),
            ManagerStatusBadge(
              own
                  ? ManagerShiftStrings.yours
                  : short
                  ? ManagerShiftStrings.short
                  : ManagerShiftStrings.over,
              tone: short && !own ? ManagerTone.danger : ManagerTone.warning,
            ),
          ],
        ),
        Text(
          '${shiftDate(shift.closedAt)} · ${shiftHour(shift.closedAt)}',
          style: BaseTextStyles.caption,
        ),
        varianceRow(shift.cash.variance),
        if (own)
          const Text(
            ManagerShiftStrings.needOtherApprover,
            style: BaseTextStyles.caption,
          )
        else
          ManagerPrimaryButton(
            label: ManagerShiftStrings.review,
            onPressed: () => _openReview(shift),
          ),
      ],
    );
  }
}
