import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/button/base_primary_button.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/features/shift/view/pending_shifts_view.dart';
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
      child: BaseWidget(
        appBar: _appBar(screen, busy ? null : () => _back(context, screen)),
        backgroundColor: BaseColor.canvas,
        body: buildLoadingOverlay(() => _body(context, screen, error)),
        footer: _footer(context, screen, busy),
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
      ShiftScreen.closing => _closing(context, controller.current!),
      ShiftScreen.result => buildShiftResult(
        context,
        controller.current!.id,
        controller.result!,
        controller.submittedNote,
      ),
      ShiftScreen.pending => buildPendingShifts(
        context,
        controller.pending,
        controller.review,
      ),
      ShiftScreen.pendingDetail => buildPendingDetail(
        context,
        controller.selectedPending!,
      ),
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
      shiftCard(
        color: BaseColor.deepPurple,
        child: BaseTextFormField(
          label: StringValue.shiftOpeningCash.toUpperCase(),
          labelColor: BaseColor.white,
          hintText: StringValue.shiftOpeningHint,
          controller: controller.openingCash,
          inputFormatters: const [BaseMoneyInputFormatter()],
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          suffixIcon: _currency(),
          inputStyle: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: BaseColor.ink,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      Text(
        StringValue.shiftQuickAmounts,
        style: Theme.of(context).textTheme.titleSmall,
      ),
      _quickAmounts(),
      shiftInfo(StringValue.shiftOpeningInfo),
      _historyShortcut(),
      if (controller.canApprove) _pendingShortcut(),
    ];
  }

  Widget _quickAmounts() {
    return Obx(() {
      final selected = controller.openingSelection.value;
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: BaseSpacing.space8,
          children: [
            for (final amount in ShiftCash.quickAmounts)
              Expanded(child: _amountButton(amount, selected == amount)),
          ],
        ),
      );
    });
  }

  Widget _amountButton(int amount, bool selected) => Semantics(
    selected: selected,
    child: OutlinedButton(
      onPressed: () => controller.selectOpening(amount),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, kMinInteractiveDimension),
        padding: const EdgeInsets.all(BaseSpacing.space4),
        backgroundColor: selected ? BaseColor.lavender : BaseColor.surface,
        foregroundColor: selected ? BaseColor.primary : BaseColor.ink,
        side: BorderSide(
          color: selected ? BaseColor.primary : BaseColor.outline,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BaseSize.radius12),
        ),
      ),
      child: Text(shiftMoney(amount), textAlign: TextAlign.center),
    ),
  );

  List<Widget> _active(BuildContext context, OpenShift shift) {
    return [
      shiftHeading(
        context,
        StringValue.shiftActiveEyebrow,
        StringValue.shiftActiveTitle,
        StringValue.shiftActiveDescription,
      ),
      _activeCard(context, shift),
      shiftCard(
        child: shiftCashRow(
          context,
          StringValue.shiftOpeningCash,
          shift.openingCash,
        ),
      ),
      _shortcut(
        StringValue.shiftClosingTitle,
        StringValue.shiftClosingShortcut,
        controller.beginClosing,
      ),
      _historyShortcut(),
      if (controller.canApprove) _pendingShortcut(),
    ];
  }

  Widget _activeCard(BuildContext context, OpenShift shift) {
    final text = Theme.of(context).textTheme;
    return shiftCard(
      color: BaseColor.deepPurple,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            StringValue.dashboardShiftOpen,
            style: text.labelSmall?.copyWith(
              color: BaseColor.lime,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            shiftNumber(shift.id),
            style: text.headlineSmall?.copyWith(
              color: BaseColor.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (shift.openedAt case final openedAt?)
            Text(
              '${StringValue.shiftStartedAt} ${shiftTime(openedAt)}',
              style: text.bodySmall?.copyWith(color: BaseColor.white),
            ),
        ],
      ),
    );
  }

  List<Widget> _closing(BuildContext context, OpenShift shift) {
    return [
      shiftHeading(
        context,
        '${shiftCode(shift.id).toUpperCase()} / ${StringValue.shiftClosingEyebrow}',
        StringValue.shiftClosingSubtitle,
        StringValue.shiftClosingDescription,
      ),
      shiftInfo(
        '${shiftCode(shift.id)} · ${StringValue.shiftActiveStatus}\n'
        '${StringValue.shiftOpeningCash}: ${shiftMoney(shift.openingCash)}',
        icon: Icons.schedule_rounded,
      ),
      if (controller.closingExpectedCash case final expectedCash?)
        shiftCard(
          child: shiftCashRow(
            context,
            StringValue.shiftExpectedCash,
            expectedCash,
          ),
        ),
      BaseTextFormField(
        label: StringValue.shiftActualCash,
        hintText: StringValue.shiftActualCashHint,
        controller: controller.actualCash,
        inputFormatters: const [BaseMoneyInputFormatter()],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        suffixIcon: _currency(),
      ),
      BaseTextFormField(
        label: StringValue.shiftNote,
        hintText: StringValue.shiftNoteHint,
        controller: controller.note,
        maxLines: 3,
        keyboardType: TextInputType.multiline,
      ),
      shiftInfo(StringValue.shiftClosingInfo),
    ];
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
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: BaseColor.primary,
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
              child: BasePrimaryButton(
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
        controller.open,
      ),
      ShiftScreen.active => (
        StringValue.dashboardResumeSales,
        null,
        () => _leave(context),
      ),
      ShiftScreen.closing => (
        StringValue.shiftConfirmClose,
        Icons.check_rounded,
        controller.close,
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
      ShiftScreen.pendingDetail => (
        StringValue.shiftApprove,
        Icons.check_rounded,
        controller.approve,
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

  Widget _currency() => const Center(
    widthFactor: 1,
    child: Text(
      StringValue.shiftCurrency,
      style: TextStyle(color: BaseColor.primary),
    ),
  );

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
