import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:mini_mart_flutter/const/manager_shift_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_widgets.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

/// Review, approval and result of one pending shift.
class ManagerApprovalView extends StatefulWidget {
  const ManagerApprovalView({
    super.key,
    required this.controller,
    required this.onLeave,
    required this.onOverview,
  });

  final ShiftController controller;
  final VoidCallback onLeave;
  final VoidCallback onOverview;

  @override
  State<ManagerApprovalView> createState() => _ManagerApprovalViewState();
}

class _ManagerApprovalViewState extends State<ManagerApprovalView> {
  final _note = TextEditingController();
  bool _confirming = false;
  late PendingShift _last = widget.controller.selectedPending!;

  ShiftController get _shifts => widget.controller;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _back() {
    if (_shifts.busy) return;
    if (_confirming) {
      setState(() => _confirming = false);
      return;
    }
    widget.onLeave();
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final screen = _shifts.screen.value;
    final shift = _last = _shifts.selectedPending ?? _last;
    final busy = _shifts.busy;
    final error = _shifts.error.value;
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: ManagerProductScaffold(
        title: _title(screen, shift.id),
        onBack: _back,
        children: [
          ..._body(screen, shift, busy),
          if (error != null) ManagerShiftMessage(error),
        ],
      ),
    );
  });

  String _title(ShiftScreen screen, int id) {
    if (screen == ShiftScreen.approved) return ManagerShiftStrings.closedTitle;
    final title = _confirming
        ? ManagerShiftStrings.approveTitle
        : ManagerShiftStrings.detailTitle;
    return '$title ${shiftNumber(id)}';
  }

  List<Widget> _body(ShiftScreen screen, PendingShift shift, bool busy) {
    if (screen == ShiftScreen.approved) return _approved(shift);
    if (screen == ShiftScreen.pendingConflict) return _conflict();
    if (_confirming) return _approval(shift, busy);
    return _detail(shift);
  }

  String _cashier(PendingShift shift) =>
      shift.cashierUsername ?? StringValue.shiftUnknownCashier;

  List<Widget> _detail(PendingShift shift) {
    final short = shift.cash.variance < 0;
    return [
      ManagerPersonHeader(
        name: _cashier(shift),
        subtitle: '${shiftDate(shift.closedAt)} · ${shiftHour(shift.closedAt)}',
        badge: const ManagerStatusBadge(
          ManagerShiftStrings.pending,
          tone: ManagerTone.warning,
        ),
      ),
      ManagerShiftCard(
        children: [
          const Text(
            ManagerShiftStrings.reconcileTitle,
            style: BaseTextStyles.sectionTitle,
          ),
          ManagerInfoRow(
            ManagerShiftStrings.expected,
            shiftMoney(shift.cash.expected),
          ),
          ManagerInfoRow(
            ManagerShiftStrings.counted,
            shiftMoney(shift.cash.actual),
          ),
          ManagerInfoRow(
            short
                ? ManagerShiftStrings.shortCash
                : ManagerShiftStrings.overCash,
            shiftMoney(shift.cash.variance.abs()),
            valueColor: varianceColor(shift.cash.variance),
            emphasized: true,
          ),
        ],
      ),
      ManagerShiftMessage(shift.note, title: ManagerShiftStrings.explanation),
      if (_shifts.ownShift)
        const ManagerNoticeBanner(message: StringValue.selfApproval)
      else
        ManagerPrimaryButton(
          label: ManagerShiftStrings.continueApprove,
          onPressed: () => setState(() => _confirming = true),
        ),
      ManagerSecondaryButton(
        muted: true,
        label: ManagerShiftStrings.backToList,
        onPressed: widget.onLeave,
      ),
    ];
  }

  List<Widget> _approval(PendingShift shift, bool busy) => [
    ManagerShiftCard(
      children: [
        Text(
          '${_cashier(shift)} · ${shiftDate(shift.closedAt)}',
          style: BaseTextStyles.sectionTitle,
        ),
        ManagerInfoRow(
          ManagerShiftStrings.counted,
          shiftMoney(shift.cash.actual),
        ),
        varianceRow(shift.cash.variance),
        ManagerProductField(
          label: ManagerShiftStrings.approveNote,
          controller: _note,
          enabled: !busy,
        ),
      ],
    ),
    ManagerNoticeBanner(
      message: '${ManagerShiftStrings.approveWarning} ${managerName()}.',
      icon: StringIcon.icAlert,
    ),
    ManagerPrimaryButton(
      label: ManagerShiftStrings.approve,
      onPressed: busy ? null : () => _approve(shift),
    ),
    ManagerSecondaryButton(
      muted: true,
      label: ManagerShiftStrings.backToReview,
      onPressed: _back,
    ),
  ];

  Future<void> _approve(PendingShift shift) async {
    final accepted = await showBaseConfirm(
      context,
      title: ConfirmStrings.approveShiftTitle,
      icon: Icons.verified_outlined,
      message: ConfirmStrings.irreversible,
      details: [(ConfirmStrings.shift, shiftNumber(shift.id))],
    );
    if (!accepted || _shifts.isClosed) return;
    _shifts.approvalNote = _note.text;
    await _shifts.approve();
  }

  List<Widget> _approved(PendingShift shift) => [
    ManagerResultHero(
      icon: Icons.check_circle_outline,
      heading:
          '${ManagerShiftStrings.approvedHeading} ${shiftNumber(shift.id)}',
      amount: shiftMoney(shift.cash.actual),
      caption: '${ManagerShiftStrings.countedBy} · ${_cashier(shift)}',
    ),
    ManagerShiftCard(
      children: [
        varianceRow(shift.cash.variance),
        ManagerInfoRow(ManagerShiftStrings.approver, managerName()),
        if (_shifts.approvalNote.trim().isNotEmpty)
          ManagerInfoRow(ManagerShiftStrings.note, _shifts.approvalNote.trim()),
      ],
    ),
    ManagerPrimaryButton(
      label: ManagerShiftStrings.history,
      onPressed: () => Get.toNamed<void>(AppPages.shiftHistory),
    ),
    ManagerSecondaryButton(
      muted: true,
      label: ManagerShiftStrings.overview,
      onPressed: widget.onOverview,
    ),
  ];

  List<Widget> _conflict() => [
    const ManagerShiftMessage(
      StringValue.shiftPendingChangedDescription,
      title: StringValue.shiftPendingChanged,
    ),
    ManagerPrimaryButton(
      label: StringValue.shiftReloadPending,
      onPressed: widget.onLeave,
    ),
  ];
}
