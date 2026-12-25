import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_personal_shift_view.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_hub_view.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_bottom_sheet.dart';
import 'package:mini_mart_flutter/features/shift/view/pending_shifts_view.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_current_card.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';

class ShiftPage extends BaseGetWidget<ShiftController> {
  const ShiftPage({
    super.key,
    this.approvalOnly = false,
    this.tabController,
    this.onLeave,
  });

  final bool approvalOnly;
  final ShiftController? tabController;
  final VoidCallback? onLeave;

  @override
  ShiftController get controller => tabController ?? super.controller;

  @override
  String? get tag => approvalOnly ? AppPages.shiftApproval : null;

  @override
  RefreshCallback? get networkRefresh =>
      approvalOnly && shiftAccess == DashboardAccess.manager
      ? null
      : controller.refreshScreen;

  @override
  bool get networkBusy => controller.screen.value == ShiftScreen.loading;

  @override
  Widget buildWidgets() =>
      Builder(builder: (context) => Obx(() => _buildPage(context)));

  Widget _buildPage(BuildContext context) {
    final screen = controller.screen.value;
    final busy = controller.busy;
    final error = controller.error.value;
    final internal =
        screen == ShiftScreen.closing ||
        (screen.isApproval && (screen != ShiftScreen.pending || !approvalOnly));
    return PopScope<void>(
      canPop: !busy && !internal,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy && internal) _back(context, screen);
      },
      child: shiftAccess == DashboardAccess.manager
          ? _managerView(context, screen, busy)
          : BaseWidget(
              appBar: _appBar(
                screen,
                busy ? null : () => _back(context, screen),
              ),
              backgroundColor: BaseColor.canvas,
              body: buildLoadingOverlay(() => _body(context, screen, error)),
              footer: _footer(context, screen, busy),
            ),
    );
  }

  Widget _managerView(BuildContext context, ShiftScreen screen, bool busy) {
    if (approvalOnly) {
      return buildLoadingOverlay(
        () => ManagerShiftHubView(
          controller: controller,
          onBack: () => _leave(context),
        ),
      );
    }
    return buildLoadingOverlay(
      () => ManagerPersonalShiftView(
        controller: controller,
        onBack: busy ? null : () => _back(context, screen),
        onLeave: () => _leave(context),
      ),
    );
  }

  BaseAppBar _appBar(ShiftScreen screen, VoidCallback? onBack) {
    final title = switch (screen) {
      ShiftScreen.opening => StringValue.shiftOpeningTitle,
      ShiftScreen.closing => StringValue.shiftClosingTitle,
      ShiftScreen.result => StringValue.shiftResultTitle,
      ShiftScreen.approved => StringValue.shiftApprovalResult,
      _ when screen.isApproval => StringValue.shiftApprovalTitle,
      _ => StringValue.dashboardShifts,
    };
    return BaseAppBar.section(
      title: title,
      onBack: onBack,
      backEnabled: onBack != null,
    );
  }

  Widget _body(BuildContext context, ShiftScreen screen, String? error) {
    if (screen == ShiftScreen.loading) {
      return Center(child: BaseWidget.buildLoading());
    }
    final items = _content(context, screen);
    return SingleChildScrollView(
      key: ValueKey(screen),
      padding: BaseSpacing.employeeAccountBody,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: BaseSize.contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in items) ...[
                item,
                const SizedBox(height: BaseSpacing.space12),
              ],
              if (error != null)
                shiftInfo(
                  error,
                  color: BaseColor.pink,
                  icon: Icons.error_outline,
                  iconColor: shiftAccess == DashboardAccess.cashier
                      ? BaseColor.returnText
                      : BaseColor.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, ShiftScreen screen) {
    return switch (screen) {
      ShiftScreen.opening => _opening(context),
      ShiftScreen.active => _active(context, controller.current!),
      ShiftScreen.result => buildShiftResult(
        context,
        controller.current!.id,
        controller.result!,
        controller.submittedNote,
        cashier: shiftAccess == DashboardAccess.cashier,
      ),
      ShiftScreen.pending => buildPendingShifts(
        context,
        controller.pending,
        controller.review,
      ),
      ShiftScreen.pendingDetail => [
        ...buildPendingDetail(context, controller.selectedPending!),
        if (controller.ownShift)
          shiftInfo(StringValue.selfApproval)
        else
          TextField(
            decoration: const InputDecoration(
              labelText: StringValue.approvalNote,
            ),
            onChanged: (text) => controller.approvalNote = text,
          ),
      ],
      ShiftScreen.approved => buildApprovedShift(
        context,
        controller.selectedPending!,
      ),
      ShiftScreen.pendingConflict => buildPendingConflict(context),
      ShiftScreen.loadError => [_historyShortcut()],
      _ => const [],
    };
  }

  List<Widget> _opening(BuildContext context) {
    return [
      shiftHeading(
        context,
        StringValue.shiftOpeningEyebrow,
        StringValue.shiftReadyTitle,
        StringValue.shiftOpeningDescription,
      ),
      _historyShortcut(),
      if (controller.canApprove) _pendingShortcut(),
    ];
  }

  List<Widget> _active(BuildContext context, OpenShift shift) {
    return [
      shiftHeading(
        context,
        StringValue.shiftActiveEyebrow,
        StringValue.shiftActiveTitle,
        StringValue.shiftActiveDescription,
      ),
      buildShiftCurrentCard(shift, showStartTime: true),
      _shortcut(
        StringValue.shiftClosingTitle,
        StringValue.shiftClosingShortcut,
        () => _closeShift(context, shift.id),
      ),
      _historyShortcut(),
      if (controller.canApprove) _pendingShortcut(),
    ];
  }

  Future<void> _closeShift(BuildContext context, int id) async {
    final shifts = controller;
    await showShiftSheet(
      Navigator.of(context, rootNavigator: true).overlay!.context,
      closingId: id,
    );
    if (!shifts.isClosed) await shifts.loadCurrent();
  }

  Widget _pendingShortcut() => _shortcut(
    StringValue.shiftPendingTitle,
    StringValue.shiftPendingDescription,
    controller.showPending,
  );

  Widget _historyShortcut() => _shortcut(
    StringValue.shiftHistoryTitle,
    StringValue.shiftHistoryDescription,
    () => Get.toNamed<void>(AppPages.shiftHistory),
  );

  Widget _shortcut(String title, String subtitle, VoidCallback onTap) {
    final radius = BorderRadius.circular(BaseSize.radius13);
    return Material(
      color: BaseColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: BaseColor.outline),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: radius),
        title: Text(title, style: BaseTextStyles.itemTitle),
        subtitle: Text(subtitle),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: shiftAccess == DashboardAccess.cashier
              ? BaseColor.tetBurgundy
              : BaseColor.primary,
        ),
        onTap: onTap,
      ),
    );
  }

  Widget? _footer(BuildContext context, ShiftScreen screen, bool busy) {
    final action = screen.isApproval
        ? _approvalFooterAction(context, screen)
        : _footerAction(context, screen);
    if (action == null) return null;
    final (label, icon, onPressed) = action;
    return ColoredBox(
      color: BaseColor.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: BaseSpacing.employeeAccountFooter,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: BaseSize.contentMaxWidth,
              ),
              child: BaseButton(
                width: double.infinity,
                label: label,
                trailingIcon: icon,
                onPressed: busy
                    ? null
                    : () {
                        FocusScope.of(context).unfocus();
                        onPressed();
                      },
              ),
            ),
          ),
        ),
      ),
    );
  }

  (String, IconData?, VoidCallback)? _footerAction(
    BuildContext context,
    ShiftScreen screen,
  ) {
    return switch (screen) {
      ShiftScreen.opening => (
        StringValue.shiftOpeningTitle,
        Icons.arrow_forward_rounded,
        () => showOpeningSheet(
          Navigator.of(context, rootNavigator: true).overlay!.context,
          controller,
        ),
      ),
      ShiftScreen.active => (
        StringValue.dashboardResumeSales,
        null,
        () => _leave(context),
      ),
      ShiftScreen.result => (
        StringValue.shiftBackToDashboard,
        null,
        () => _leave(context),
      ),
      ShiftScreen.loadError => (
        StringValue.dashboardRetry,
        null,
        controller.loadCurrent,
      ),
      _ => null,
    };
  }

  (String, IconData?, VoidCallback) _approvalFooterAction(
    BuildContext context,
    ShiftScreen screen,
  ) {
    return switch (screen) {
      ShiftScreen.pending
          when controller.pending == null && controller.error.value != null =>
        (StringValue.shiftReloadPending, null, controller.showPending),
      ShiftScreen.pendingDetail when controller.ownShift => (
        StringValue.shiftSeePending,
        null,
        controller.backFromReview,
      ),
      ShiftScreen.pendingDetail => (
        StringValue.shiftApprove,
        Icons.check_rounded,
        () => _confirmApprove(context),
      ),
      ShiftScreen.approved => (
        StringValue.shiftSeePending,
        null,
        controller.showPending,
      ),
      ShiftScreen.pendingConflict => (
        StringValue.shiftReloadPending,
        null,
        controller.showPending,
      ),
      _ => (StringValue.shiftBackToDashboard, null, () => _leave(context)),
    };
  }

  Future<void> _confirmApprove(BuildContext context) async {
    final shift = controller.selectedPending;
    if (shift == null) return;
    final accepted = await showBaseConfirm(
      context,
      title: ConfirmStrings.approveShiftTitle,
      icon: Icons.verified_outlined,
      message: ConfirmStrings.irreversible,
      details: [(ConfirmStrings.shift, shiftNumber(shift.id))],
    );
    if (accepted && !controller.isClosed) await controller.approve();
  }

  void _back(BuildContext context, ShiftScreen screen) {
    switch (screen) {
      case ShiftScreen.pendingDetail:
        controller.backFromReview();
      case ShiftScreen.approved || ShiftScreen.pendingConflict:
        controller.showPending();
      case ShiftScreen.closing:
        controller.backToCurrent();
      case ShiftScreen.pending when !approvalOnly:
        controller.backToCurrent();
      default:
        _leave(context);
    }
  }

  void _leave(BuildContext context) {
    if (onLeave case final leave?) {
      leave();
      return;
    }
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
      return;
    }
    Get.offAllNamed<void>(AppPages.dashboard);
  }
}
