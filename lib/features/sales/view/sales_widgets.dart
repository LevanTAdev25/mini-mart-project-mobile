import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_primary_button.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

String saleMoney(int amount) =>
    '${ShiftCash.format(amount)} ${SalesStrings.currency}';
String salePrice(String amount) => saleMoney(ShiftCash.fromJson(amount));

class SaleFooter extends StatelessWidget {
  const SaleFooter({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) => Material(
    color: BaseColor.surface,
    child: SafeArea(
      top: false,
      minimum: BaseSpacing.employeeAccountFooter,
      child: loading
          ? Center(heightFactor: 1, child: BaseWidget.buildLoading())
          : BasePrimaryButton(
              label: label,
              onPressed: onPressed,
              trailingIcon: icon,
            ),
    ),
  );
}

class SaleQuantity extends StatelessWidget {
  const SaleQuantity({
    super.key,
    required this.quantity,
    required this.onAdd,
    this.onRemove,
  });

  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (onRemove != null) ...[
        IconButton.filledTonal(
          tooltip: SalesStrings.minus,
          onPressed: onRemove,
          icon: const Icon(Icons.remove, size: 18),
        ),
        Text(
          quantity.toString(),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
      IconButton.filledTonal(
        tooltip: SalesStrings.plus,
        onPressed: onAdd,
        icon: const Icon(Icons.add, size: 18),
      ),
    ],
  );
}
