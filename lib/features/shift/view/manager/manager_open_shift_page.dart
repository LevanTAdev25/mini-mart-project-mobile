import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:mini_mart_flutter/const/manager_shift_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_widgets.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';

class ManagerOpenShiftPage extends StatelessWidget {
  const ManagerOpenShiftPage({super.key, required this.controller});

  final ShiftController controller;

  @override
  Widget build(BuildContext context) => Obx(() {
    final busy = controller.busy;
    final error = controller.error.value;
    return PopScope(
      canPop: !busy,
      child: ManagerProductScaffold(
        title: ManagerShiftStrings.openMine,
        children: [
          _card(busy),
          const ManagerNoticeBanner(message: ManagerShiftStrings.oneShift),
          if (error != null) ManagerShiftMessage(error),
          ManagerPrimaryButton(
            label: ManagerShiftStrings.openAndSell,
            onPressed: busy ? null : () => _open(context),
          ),
          ManagerSecondaryButton(
            muted: true,
            label: ManagerShiftStrings.cancel,
            onPressed: busy ? null : () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  });

  Widget _card(bool busy) => ManagerShiftCard(
    children: [
      Text(managerName(), style: BaseTextStyles.sectionTitle),
      Text(
        '${shiftDate(DateTime.now())} · ${ManagerShiftStrings.managerRole}',
        style: BaseTextStyles.caption,
      ),
      ManagerProductField(
        label: ManagerShiftStrings.openingCash,
        controller: controller.openingCash,
        hintText: StringValue.shiftOpeningHint,
        enabled: !busy,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: const [BaseMoneyInputFormatter()],
      ),
    ],
  );

  Future<void> _open(BuildContext context) async {
    final amount = ShiftCash.parseInput(controller.openingCash.text);
    // Invalid input goes straight to the controller, which reports the error.
    if (amount != null) {
      final accepted = await showBaseConfirm(
        context,
        title: ConfirmStrings.openShiftTitle,
        icon: Icons.lock_open_outlined,
        details: [(StringValue.shiftOpeningCash, shiftMoney(amount))],
      );
      if (!accepted || !context.mounted) return;
    }
    await controller.open();
    if (!context.mounted || controller.screen.value != ShiftScreen.active) {
      return;
    }
    Navigator.of(context).pop();
    Get.toNamed<void>(AppPages.sales);
  }
}
