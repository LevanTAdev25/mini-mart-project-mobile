import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';

class EditUnitPage extends StatefulWidget {
  const EditUnitPage({
    super.key,
    required this.products,
    required this.product,
    required this.unit,
  });

  final ProductController products;
  final Product product;
  final ProductUnit unit;

  @override
  State<EditUnitPage> createState() => _EditUnitPageState();
}

class _EditUnitPageState extends BaseProductForm<EditUnitPage> {
  late final _name = TextEditingController(text: widget.unit.name);
  late final _price = TextEditingController(
    text: ProductInput.displayMoney(widget.unit.price),
  );
  late final _barcode = TextEditingController(text: widget.unit.barcode);

  @override
  ProductController get products => widget.products;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _barcode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => formPage(
    title: ProductStrings.editUnit,
    action: ProductStrings.saveUnit,
    onSubmit: _save,
    fields: [
      ProductHeading(
        eyebrow: widget.product.name.toUpperCase(),
        title: ProductStrings.editUnitTitle,
        subtitle: ProductStrings.editUnitHint,
      ),
      ProductField(
        label: ProductStrings.unitName,
        controller: _name,
        validator: ProductInput.requiredText,
      ),
      ProductField(
        label: ProductStrings.price,
        controller: _price,
        validator: ProductInput.money,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      ProductField(label: ProductStrings.barcode, controller: _barcode),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _barcode.clear,
          child: const Text(ProductStrings.removeBarcode),
        ),
      ),
      _conversion(),
    ],
  );

  Widget _conversion() => ProductPanel(
    color: BaseColor.lavender,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BaseSpacing.space4,
      children: [
        const ProductSection(title: ProductStrings.stockRate),
        Text(
          ProductStrings.conversion(
            widget.unit.name,
            widget.unit.rate,
            widget.product.baseUnit,
          ),
        ),
      ],
    ),
  );

  Future<void> _save() async {
    final unit = widget.unit;
    final name = _name.text.trim();
    final price = ProductInput.parseMoney(_price.text);
    final barcode = ProductInput.optionalText(_barcode.text);
    if (name == unit.name &&
        price == num.tryParse(unit.price) &&
        barcode == unit.barcode) {
      return;
    }
    await submit(
      () => products.saveUnit(widget.product, unit, name, price!, barcode),
      (product) => Navigator.of(context).pop(product),
    );
  }
}
