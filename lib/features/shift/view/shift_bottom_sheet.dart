import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/base/widget/base_network_refresh.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
import 'package:mini_mart_flutter/base/widget/base_bottom_sheet.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_controller.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_sheet_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/features/shift/repository/shift_repository.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';

Future<void> showOpeningSheet(
  BuildContext context,
  ShiftController controller,
) => showBaseBottomSheet(
  context,
  (sheet) => Obx(() => _content(sheet, controller)),
  dismissible: true,
);

DashboardAccess get shiftAccess =>
    DashboardAccess.fromRole(Get.find<AuthService>().getToken()?.user?.role);

Future<void> showPersonalShift(BuildContext context) async {
  if (shiftAccess == DashboardAccess.manager) {
    await Get.toNamed<void>(AppPages.shifts);
    return;
  }
  await showShiftSheet(context);
}

Future<void> showShiftSheet(BuildContext context, {int? closingId}) =>
    showBaseBottomSheet(
      context,
      (context) => GetBuilder<ShiftSheetController>(
        global: false,
        init: ShiftSheetController(ShiftRepository(BaseApi().dio)),
        builder: (controller) => BaseNetworkRefresh(
          controller: controller,
          busy: () => controller.screen.value == ShiftScreen.loading,
          refresh: controller.refreshScreen,
          child: Obx(() {
            final screen = controller.screen.value;
            if (closingId != null &&
                (screen == ShiftScreen.opening ||
                    screen == ShiftScreen.closing &&
                        controller.current?.id != closingId)) {
              return saleAction(
                StringValue.dashboardRetry,
                () => Navigator.pop(context),
              );
            }
            return _content(context, controller);
          }),
        ),
      ),
      dismissible: true,
    );

Widget _content(BuildContext context, ShiftController c) {
  final busy = c.busy;
  final screen = c.screen.value;
  final content = PopScope(
    canPop: !busy,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        ..._fields(context, c, screen),
        if (c.error.value case final message?)
          Text(
            message,
            style: BaseTextStyles.itemTitle.copyWith(color: BaseColor.pos),
          ),
        // The native drag handle sits outside the form's hit-test area.
        if (busy && screen != ShiftScreen.loading)
          OverlayPortal(
            controller: OverlayPortalController()..show(),
            overlayChildBuilder: (_) => const ModalBarrier(dismissible: false),
            child: const LinearProgressIndicator(color: BaseColor.pos),
          ),
        ..._actions(context, c, screen),
        if (screen != ShiftScreen.loading &&
            shiftAccess == DashboardAccess.admin)
          _historyButton(busy),
      ],
    ),
  );
  if (shiftAccess != DashboardAccess.cashier) return content;
  return Form(key: c.cashierForm, child: content);
}

Widget _historyButton(bool busy) => BaseButton.action(
  role: BaseButtonRole.text,
  onPressed: busy ? null : () => Get.toNamed<void>(AppPages.shiftHistory),
  icon: const Icon(Icons.history_rounded),
  child: const Text(StringValue.shiftHistoryTitle),
);

List<Widget> _fields(
  BuildContext context,
  ShiftController c,
  ShiftScreen screen,
) {
  switch (screen) {
    case ShiftScreen.opening:
      return [
        Text(CashierStrings.open, style: BaseTextStyles.screenTitle),
        Text(
          CashierStrings.openingHint,
          style: BaseTextStyles.body.copyWith(color: BaseColor.posMuted),
        ),
        _cash(c, CashierStrings.openingLabel, c.openingCash),
        _amounts(c),
        _notice(CashierStrings.openingNotice),
      ];
    case ShiftScreen.closing:
      return c is ShiftSheetController ? _closing(c) : [];
    case ShiftScreen.result:
      return buildShiftResult(
        context,
        c.current!.id,
        c.result!,
        c.submittedNote,
        cashier: shiftAccess == DashboardAccess.cashier,
      );
    case ShiftScreen.loading:
      return [saleSkeleton(rows: 3, icon: false)];
    default:
      return [];
  }
}

Widget _cash(ShiftController c, String label, TextEditingController field) =>
    BaseTextFormField(
      label: label,
      hintText: shiftAccess == DashboardAccess.cashier && field == c.actualCash
          ? CashierStrings.closingHint
          : StringValue.shiftOpeningHint,
      validator: shiftAccess == DashboardAccess.cashier ? c.validateCash : null,
      controller: field,
      inputStyle: BaseTextStyles.screenTitle.copyWith(color: BaseColor.pos),
      inputFormatters: const [BaseMoneyInputFormatter()],
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      suffixIcon: Center(
        widthFactor: 1,
        child: Text(
          StringValue.shiftCurrency,
          style: BaseTextStyles.sectionTitle,
        ),
      ),
    );

Widget _amounts(ShiftController c) => IntrinsicHeight(
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      for (final amount
          in c is ShiftSheetController
              ? ShiftSheetController.amounts
              : ShiftCash.quickAmounts)
        Expanded(child: _option(c, amount)),
    ],
  ),
);

Widget _option(ShiftController c, int amount) {
  final selected = c.openingSelection.value == amount;
  return BaseButton.decoratedLabel(
    appearance: BaseButtonAppearance.batch,
    selected: selected,
    height: 42,
    onPressed: () {
      c.selectOpening(amount);
      c.cashierForm.currentState?.validate();
    },
    label: shiftMoney(amount),
  );
}

List<Widget> _closing(ShiftSheetController c) {
  final shift = c.current!;
  final expected = c.closingExpectedCash;
  return [
    Text(
      '${StringValue.shiftClosingTitle} #${shift.id} ${CashierStrings.reconcile}',
      style: BaseTextStyles.screenTitle,
    ),
    salePanel(
      Column(
        spacing: 8,
        children: [
          saleRow(StringValue.shiftOpeningCash, shiftMoney(shift.openingCash)),
          if (expected != null) ...[
            saleRow(
              CashierStrings.revenue,
              shiftMoney(expected - shift.openingCash),
            ),
            const Divider(height: 1, color: BaseColor.posLine),
            saleRow(
              StringValue.shiftExpectedCash,
              shiftMoney(expected),
              strong: true,
            ),
          ],
        ],
      ),
    ),
    _cash(c, CashierStrings.actual, c.actualCash),
    ValueListenableBuilder(
      valueListenable: c.actualCash,
      builder: (_, _, _) => _explanation(c),
    ),
  ];
}

Widget _explanation(ShiftSheetController c) {
  final variance = c.variance;
  final mismatch = variance != null && variance != 0;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      if (mismatch)
        _notice(
          '${CashierStrings.variance}: ${shiftMoney(variance)}\n${StringValue.shiftClosingInfo}',
        ),
      BaseTextFormField(
        label: mismatch ? CashierStrings.note : StringValue.shiftNote,
        hintText: StringValue.shiftNoteHint,
        controller: c.note,
        validator: shiftAccess == DashboardAccess.cashier
            ? c.validateNote
            : null,
        maxLines: 2,
        keyboardType: TextInputType.multiline,
      ),
    ],
  );
}

Widget _notice(String label) => Container(
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    color: BaseColor.splashCream,
    borderRadius: BorderRadius.circular(12),
  ),
  child: Row(
    spacing: 8,
    children: [
      const Icon(Icons.info_outline, color: BaseColor.pos, size: 18),
      Expanded(
        child: Text(
          label,
          style: BaseTextStyles.caption.copyWith(color: BaseColor.loginRed),
        ),
      ),
    ],
  ),
);

Future<void> _openShift(BuildContext context, ShiftController c) async {
  if (c.cashierForm.currentState?.validate() == false) return;
  final amount = ShiftCash.parseInput(c.openingCash.text);
  if (amount != null) {
    final accepted = await showBaseConfirm(
      context,
      title: ConfirmStrings.openShiftTitle,
      icon: Icons.lock_open_outlined,
      details: [(StringValue.shiftOpeningCash, shiftMoney(amount))],
    );
    if (!accepted || !context.mounted) return;
  }
  await c.open();
  if (context.mounted && c.screen.value == ShiftScreen.active) {
    Navigator.pop(context);
  }
}

Future<void> _closeShift(BuildContext context, ShiftSheetController c) async {
  if (c.cashierForm.currentState?.validate() == false) return;
  final amount = ShiftCash.parseInput(c.actualCash.text);
  final needsNote = c.validateNote(c.note.text) != null;
  if (amount != null && !needsNote) {
    final accepted = await showBaseConfirm(
      context,
      title: ConfirmStrings.closeShiftTitle,
      icon: Icons.lock_clock_outlined,
      message: ConfirmStrings.irreversible,
      details: [
        (CashierStrings.actual, shiftMoney(amount)),
        if (c.variance case final variance?)
          (CashierStrings.variance, shiftMoney(variance)),
      ],
    );
    if (!accepted || !context.mounted) return;
  }
  await c.close();
}

List<Widget> _actions(
  BuildContext context,
  ShiftController c,
  ShiftScreen screen,
) {
  switch (screen) {
    case ShiftScreen.opening:
      return [saleAction(CashierStrings.confirm, () => _openShift(context, c))];
    case ShiftScreen.closing:
      if (c is! ShiftSheetController) return [];
      return [
        ValueListenableBuilder(
          valueListenable: c.actualCash,
          builder: (_, _, _) => saleAction(
            (c.variance ?? 0) == 0
                ? StringValue.shiftConfirmClose
                : CashierStrings.submitNote,
            () => _closeShift(context, c),
          ),
        ),
        saleAction(CashierStrings.recount, c.actualCash.clear, secondary: true),
      ];
    case ShiftScreen.loadError:
      return [saleAction(StringValue.dashboardRetry, c.loadCurrent)];
    case ShiftScreen.result:
      return [
        saleAction(
          StringValue.shiftBackToDashboard,
          () => Navigator.pop(context),
        ),
      ];
    default:
      return [];
  }
}
