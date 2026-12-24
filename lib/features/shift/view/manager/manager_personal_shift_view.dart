import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/manager_shift_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_close_shift_view.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_open_shift_page.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_widgets.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';

/// The manager's own shift: not opened, open, closing and result.
class ManagerPersonalShiftView extends StatelessWidget {
  const ManagerPersonalShiftView({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onLeave,
  });

  final ShiftController controller;
  final VoidCallback? onBack;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) => Obx(() {
    final screen = controller.screen.value;
    final error = controller.error.value;
    return ManagerProductScaffold(
      title: _title(screen),
      onBack: onBack ?? () {},
      children: [
        ..._content(context, screen),
        if (error != null) ManagerShiftMessage(error),
      ],
    );
  });

  String _title(ShiftScreen screen) {
    final id = controller.current?.id;
    final number = id == null ? '' : shiftNumber(id);
    return switch (screen) {
      ShiftScreen.closing => '${ManagerShiftStrings.closeTitle} $number',
      ShiftScreen.result =>
        controller.result?.isBalanced ?? false
            ? ManagerShiftStrings.closedTitle
            : ManagerShiftStrings.sentTitle,
      _ => ManagerShiftStrings.myShift,
    };
  }

  List<Widget> _content(BuildContext context, ShiftScreen screen) {
    return switch (screen) {
      ShiftScreen.loading => const [ManagerShiftSkeleton()],
      ShiftScreen.opening => _notOpened(context),
      ShiftScreen.active => _active(controller.current!),
      ShiftScreen.closing => [ManagerCloseShiftForm(controller: controller)],
      ShiftScreen.result => _result(),
      _ => [
        ManagerPrimaryButton(
          label: StringValue.dashboardRetry,
          onPressed: controller.loadCurrent,
        ),
        ..._links(),
      ],
    };
  }

  List<Widget> _links() => [
    ManagerSecondaryButton(
      label: StringValue.shiftHistoryTitle,
      onPressed: () => Get.toNamed<void>(AppPages.shiftHistory),
    ),
    ManagerSecondaryButton(
      label: ManagerShiftStrings.storeShifts,
      onPressed: () => Get.toNamed<void>(AppPages.shiftApproval),
    ),
  ];

  List<Widget> _notOpened(BuildContext context) => [
    Column(
      spacing: BaseSpacing.space8,
      children: [
        const Icon(Icons.schedule, size: 40, color: BaseColor.tetMuted),
        const Text(
          ManagerShiftStrings.notOpened,
          style: BaseTextStyles.screenTitle,
        ),
        Text(
          ManagerShiftStrings.notOpenedHint,
          textAlign: TextAlign.center,
          style: BaseTextStyles.body.copyWith(color: BaseColor.tetMuted),
        ),
      ],
    ),
    ManagerPrimaryButton(
      label: ManagerShiftStrings.openSale,
      onPressed: () => Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(
          builder: (_) => ManagerOpenShiftPage(controller: controller),
        ),
      ),
    ),
    ..._links(),
  ];

  List<Widget> _active(OpenShift shift) => [
    ManagerPersonHeader(
      name: managerName(),
      subtitle: [
        '${StringValue.shiftCode} ${shiftNumber(shift.id)}',
        if (shift.openedAt case final opened?)
          '${StringValue.shiftStartedAt} ${shiftTime(opened)}',
      ].join(' · '),
      badge: const ManagerStatusBadge(
        ManagerShiftStrings.open,
        tone: ManagerTone.success,
      ),
    ),
    ManagerShiftCard(
      children: [
        ManagerInfoRow(
          StringValue.shiftOpeningCash,
          shiftMoney(shift.openingCash),
          emphasized: true,
        ),
        if (shift.expectedCash case final expected?)
          ManagerInfoRow(
            ManagerShiftStrings.expectedCash,
            shiftMoney(expected),
          ),
      ],
    ),
    ManagerPrimaryButton(
      label: ManagerShiftStrings.sell,
      onPressed: () => Get.toNamed<void>(AppPages.sales),
    ),
    ManagerDangerButton(
      label: ManagerShiftStrings.closeMine,
      onPressed: controller.beginClosing,
    ),
    ..._links(),
  ];

  List<Widget> _result() {
    final cash = controller.result!;
    final id = shiftNumber(controller.current!.id);
    return [
      ManagerResultHero(
        icon: cash.isBalanced ? Icons.check_circle_outline : Icons.schedule,
        heading: cash.isBalanced
            ? '${ManagerShiftStrings.resultClosed} '
                  '${StringValue.shiftCode.toLowerCase()} $id'
            : '${StringValue.shiftCode} $id ${ManagerShiftStrings.sentHeading}',
      ),
      ManagerShiftCard(
        children: [
          ManagerInfoRow(
            ManagerShiftStrings.countedCash,
            shiftMoney(cash.actual),
          ),
          varianceRow(cash.variance),
          if (!cash.isBalanced)
            const Text(
              ManagerShiftStrings.cannotSelfApprove,
              style: BaseTextStyles.caption,
            ),
        ],
      ),
      ManagerPrimaryButton(
        label: ManagerShiftStrings.overview,
        onPressed: onLeave,
      ),
    ];
  }
}
