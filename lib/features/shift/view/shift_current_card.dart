import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';

Widget buildShiftCurrentCard(OpenShift shift, {bool showStartTime = false}) {
  final expected = shift.expectedCash;
  final caption = BaseTextStyles.caption.copyWith(color: BaseColor.white);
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
            style: caption,
          ),
        if (expected != null) ..._expectedAmount(expected),
        Text(
          '${StringValue.shiftOpeningCash}: ${shiftMoney(shift.openingCash)}',
          style: caption,
        ),
        if (expected != null)
          Text(
            '${CashierStrings.revenue}: ${shiftMoney(expected - shift.openingCash)}',
            style: caption,
          ),
      ],
    ),
  );
}

List<Widget> _expectedAmount(int expected) => [
  Text(
    StringValue.shiftExpectedCash,
    style: BaseTextStyles.caption.copyWith(color: BaseColor.splashGold),
  ),
  Text(
    shiftMoney(expected),
    style: BaseTextStyles.metric.copyWith(color: BaseColor.white),
  ),
];

Widget _currentTitle(int id) => Wrap(
  spacing: 10,
  runSpacing: 6,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: [
    Text(
      '${CashierStrings.currentShift} #$id',
      style: BaseTextStyles.itemTitle.copyWith(color: BaseColor.white),
    ),
    const BaseBadge(StringValue.shiftActiveStatus, color: BaseColor.posMint),
  ],
);
