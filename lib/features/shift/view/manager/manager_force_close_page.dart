import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:mini_mart_flutter/const/manager_shift_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_history_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_history.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_widgets.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class ManagerForceClosePage extends StatefulWidget {
  const ManagerForceClosePage({
    super.key,
    required this.history,
    required this.entry,
  });

  final ShiftHistoryController history;
  final ShiftHistoryEntry entry;

  @override
  State<ManagerForceClosePage> createState() => _ManagerForceClosePageState();
}

class _ManagerForceClosePageState extends State<ManagerForceClosePage> {
  final _form = GlobalKey<FormState>();
  final _cash = TextEditingController();
  final _reason = TextEditingController();
  int? _closed;

  ShiftHistoryEntry get _entry => widget.entry;
  String get _name => _entry.cashier ?? StringValue.shiftUnknownCashier;

  int? _variance(int? actual) {
    final expected = _entry.expected;
    if (actual == null || expected == null) return null;
    return actual - expected;
  }

  @override
  void dispose() {
    _cash.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final closed = _closed;
    return Obx(() {
      final busy = widget.history.isLoadingOverlay.value;
      final error = widget.history.error.value;
      return PopScope(
        canPop: !busy,
        child: ManagerProductScaffold(
          title: closed == null
              ? ManagerShiftStrings.forceTitle
              : ManagerShiftStrings.forceResult,
          children: closed == null ? _fields(busy, error) : _result(closed),
        ),
      );
    });
  }

  List<Widget> _fields(bool busy, String? error) => [
    const ManagerNoticeBanner(
      message: ManagerShiftStrings.forceWarning,
      icon: StringIcon.icAlert,
    ),
    Form(key: _form, child: _card(busy)),
    const ManagerNoticeBanner(message: ManagerShiftStrings.forceHint),
    if (error != null) ManagerShiftMessage(error),
    ManagerCautionButton(
      label: ManagerShiftStrings.forceConfirm,
      onPressed: busy ? null : _submit,
    ),
    ManagerSecondaryButton(
      muted: true,
      label: ManagerShiftStrings.cancel,
      onPressed: busy ? null : () => Navigator.of(context).pop(),
    ),
  ];

  Widget _card(bool busy) => ManagerShiftCard(
    children: [
      Text(
        '${StringValue.shiftCode} ${shiftNumber(_entry.id)} · $_name',
        style: BaseTextStyles.sectionTitle,
      ),
      if (_entry.expected case final expected?)
        ManagerInfoRow(ManagerShiftStrings.expectedCash, shiftMoney(expected)),
      ManagerProductField(
        label: ManagerShiftStrings.countedInDrawer,
        controller: _cash,
        enabled: !busy,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: const [BaseMoneyInputFormatter()],
        validator: (value) => ShiftCash.parseInput(value ?? '') == null
            ? StringValue.shiftInvalidCash
            : null,
      ),
      ValueListenableBuilder(
        valueListenable: _cash,
        builder: (_, _, _) {
          final variance = _variance(ShiftCash.parseInput(_cash.text));
          return variance == null
              ? const SizedBox.shrink()
              : varianceRow(variance);
        },
      ),
      ManagerProductField(
        label: ManagerShiftStrings.forceReason,
        controller: _reason,
        enabled: !busy,
        validator: (value) {
          final length = value?.trim().length ?? 0;
          return length < 3 || length > 500 ? StringValue.forceReason : null;
        },
      ),
    ],
  );

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final actual = ShiftCash.parseInput(_cash.text)!;
    final accepted = await showBaseConfirm(
      context,
      title: ConfirmStrings.closeShiftTitle,
      icon: Icons.lock_clock_outlined,
      message: ConfirmStrings.irreversible,
      details: [
        (ConfirmStrings.shift, shiftNumber(_entry.id)),
        (ManagerShiftStrings.countedCash, shiftMoney(actual)),
      ],
    );
    if (!accepted || !mounted) return;
    final done = await widget.history.forceClose(
      _entry,
      _cash.text,
      _reason.text,
    );
    if (done && mounted) setState(() => _closed = actual);
  }

  List<Widget> _result(int actual) {
    final variance = _variance(actual);
    return [
      ManagerResultHero(
        icon: Icons.check_circle_outline,
        heading: '${ManagerShiftStrings.forced} ${shiftNumber(_entry.id)}',
        amount: shiftMoney(actual),
        caption: switch (variance) {
          null => null,
          0 => ManagerShiftStrings.drawerMatches,
          _ => ManagerShiftStrings.awaiting,
        },
      ),
      ManagerShiftCard(
        children: [
          ManagerInfoRow(ManagerShiftStrings.cashier, _name),
          ManagerInfoRow(ManagerShiftStrings.closer, managerName()),
          if (variance != null) varianceRow(variance),
          ManagerInfoRow(ManagerShiftStrings.reason, _reason.text.trim()),
        ],
      ),
      ManagerPrimaryButton(
        label: ManagerShiftStrings.history,
        onPressed: () => Get.toNamed<void>(AppPages.shiftHistory),
      ),
      ManagerSecondaryButton(
        muted: true,
        label: ManagerShiftStrings.overview,
        onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    ];
  }
}
