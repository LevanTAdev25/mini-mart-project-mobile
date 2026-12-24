import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';

Widget buildShiftCurrentCard(OpenShift shift, {bool showStartTime = false}) {
  final expected = shift.expectedCash;
  return Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: BaseColor.posGradient,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        _currentTitle(shift.id),
        if (shift.openedAt case final openedAt? when showStartTime)
          Text(
            '${StringValue.shiftStartedAt} ${shiftTime(openedAt)}',
            style: posText(12, color: BaseColor.white),
          ),
        if (expected != null) ...[
          Text(
            StringValue.shiftExpectedCash,
            style: posText(12, color: BaseColor.splashGold),
          ),
          Text(shiftMoney(expected), style: posBold(24, BaseColor.white)),
        ],
        Text(
          '${StringValue.shiftOpeningCash}: ${shiftMoney(shift.openingCash)}',
          style: posText(12, color: BaseColor.white),
        ),
        if (expected != null)
          Text(
            '${CashierStrings.revenue}: ${shiftMoney(expected - shift.openingCash)}',
            style: posText(12, color: BaseColor.white),
          ),
      ],
    ),
  );
}

Widget _currentTitle(int id) => Wrap(
  spacing: 10,
  runSpacing: 6,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: [
    Text(
      '${CashierStrings.currentShift} #$id',
      style: posBold(15, BaseColor.white),
    ),
    const BaseBadge(StringValue.shiftActiveStatus, color: BaseColor.posMint),
  ],
);
