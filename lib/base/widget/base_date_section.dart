import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';

typedef DatedRow<T> = ({T item, DateTime day, int? count});

List<DatedRow<T>> groupByVietnamDay<T>(
  Iterable<T> rows,
  DateTime Function(T) timestamp,
) {
  final groups = <DateTime, List<T>>{};
  for (final row in rows) {
    final date = InvoiceStrings.vietnam(timestamp(row));
    final day = DateTime.utc(date.year, date.month, date.day);
    (groups[day] ??= []).add(row);
  }
  final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final day in days)
      for (final (index, item) in groups[day]!.indexed)
        (item: item, day: day, count: index == 0 ? groups[day]!.length : null),
  ];
}

class BaseDateSection extends StatelessWidget {
  const BaseDateSection({
    super.key,
    required this.day,
    required this.count,
    required this.partial,
    required this.child,
  });

  final DateTime day;
  final String count;
  final bool partial;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: BaseSpacing.space8,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: BaseSpacing.space8,
        children: [
          Text(
            InvoiceStrings.dayLabel(day, DateTime.now()),
            style: BaseTextStyles.itemTitle,
          ),
          Text(
            partial ? CashierStrings.loaded(count) : count,
            style: BaseTextStyles.caption.copyWith(color: BaseColor.posMuted),
          ),
        ],
      ),
      child,
    ],
  );
}
