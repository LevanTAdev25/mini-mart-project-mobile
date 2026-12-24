import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:mini_mart_flutter/const/manager_shift_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_widgets.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class ManagerCloseShiftForm extends StatelessWidget {
  const ManagerCloseShiftForm({super.key, required this.controller});

  final ShiftController controller;

  int? get _variance {
    final actual = ShiftCash.parseInput(controller.actualCash.text);
    final expected = controller.closingExpectedCash;
    if (actual == null || expected == null) return null;
    return actual - expected;
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final busy = controller.busy;
    return ValueListenableBuilder(
      valueListenable: controller.actualCash,
      builder: (context, _, _) {
        final mismatch = (_variance ?? 0) != 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: BaseSpacing.space12,
          children: [
            _card(busy, mismatch),
            if (mismatch)
              const ManagerNoticeBanner(
                message: ManagerShiftStrings.mismatchWarning,
                icon: StringIcon.icAlert,
              ),
            ManagerPrimaryButton(
              label: mismatch
                  ? ManagerShiftStrings.sendForApproval
                  : ManagerShiftStrings.closeSubmit,
              onPressed: busy ? null : () => _close(context),
            ),
          ],
        );
      },
    );
  });

  Widget _card(bool busy, bool mismatch) {
    final shift = controller.current!;
    final expected = controller.closingExpectedCash;
    return ManagerShiftCard(
      children: [
        ManagerInfoRow(
          StringValue.shiftOpeningCash,
          shiftMoney(shift.openingCash),
        ),
        if (expected != null) ...[
          ManagerInfoRow(
            ManagerShiftStrings.netCash,
            shiftMoney(expected - shift.openingCash),
          ),
          ManagerInfoRow(
            ManagerShiftStrings.expected,
            shiftMoney(expected),
            emphasized: true,
          ),
        ],
        ManagerProductField(
          label: ManagerShiftStrings.countedCash,
          controller: controller.actualCash,
          enabled: !busy,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [BaseMoneyInputFormatter()],
        ),
        if (_variance case final variance?) varianceRow(variance),
        ManagerProductField(
          label: mismatch
              ? ManagerShiftStrings.requiredNote
              : ManagerShiftStrings.note,
          controller: controller.note,
          enabled: !busy,
        ),
      ],
    );
  }

  Future<void> _close(BuildContext context) async {
    final amount = ShiftCash.parseInput(controller.actualCash.text);
    if ((_variance ?? 0) != 0 && controller.note.text.trim().isEmpty) {
      controller.error.value = StringValue.shiftNoteRequired;
      return;
    }
    if (amount != null) {
      final accepted = await showBaseConfirm(
        context,
        title: ConfirmStrings.closeShiftTitle,
        icon: Icons.lock_clock_outlined,
        message: ConfirmStrings.irreversible,
        details: [(ManagerShiftStrings.countedCash, shiftMoney(amount))],
      );
      if (!accepted || controller.isClosed) return;
    }
    await controller.close();
  }
}
