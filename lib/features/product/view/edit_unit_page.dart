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
  final ProductUnit? unit;

  @override
  State<EditUnitPage> createState() => _EditUnitPageState();
}

class _EditUnitPageState extends BaseProductForm<EditUnitPage> {
  final _rate = TextEditingController();
  late final _name = TextEditingController(text: widget.unit?.name);
  late final _price = TextEditingController(
    text: widget.unit == null
        ? null
        : ProductInput.displayMoney(widget.unit!.price),
  );
  late final _barcode = TextEditingController(text: widget.unit?.barcode);

  @override
  ProductController get products => widget.products;

  @override
  void dispose() {
    _rate.dispose();
    _name.dispose();
    _price.dispose();
    _barcode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => formPage(
    title: widget.unit == null
        ? ProductStrings.addUnit
        : ProductStrings.editUnit,
    action: ProductStrings.saveUnit,
    onSubmit: _save,
    fields: [
      ProductHeading(
        eyebrow: widget.product.name.toUpperCase(),
        title: widget.unit == null
            ? ProductStrings.addUnit
            : ProductStrings.editUnitTitle,
        subtitle: ProductStrings.editUnitHint,
      ),
      _unitFields(),
      if (widget.unit != null) _conversion(),
    ],
  );

  Widget _unitFields() => ProductPanel(
    color: BaseColor.lavender,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space12,
      children: [
        _identity(),
        ProductFields(
          children: [
            ProductField(
              label: ProductStrings.price,
              controller: _price,
              validator: ProductInput.money,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            ProductField(label: ProductStrings.barcode, controller: _barcode),
          ],
        ),
        if (widget.unit == null)
          UnitPreview(name: _name, rate: _rate, base: widget.product.baseUnit),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _barcode.clear,
            icon: const Icon(Icons.backspace_outlined),
            label: const Text(ProductStrings.removeBarcode),
          ),
        ),
      ],
    ),
  );
  Widget _identity() => ProductFields(
    children: [
      ProductField(
        label: ProductStrings.unitName,
        controller: _name,
        validator: ProductInput.requiredText,
      ),
      if (widget.unit == null)
        ProductField(
          label: ProductStrings.rate,
          controller: _rate,
          validator: ProductInput.positiveInt,
          keyboardType: TextInputType.number,
        ),
    ],
  );

  Widget _conversion() => ProductPanel(
    color: BaseColor.lime,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BaseSpacing.space4,
      children: [
        const ProductSection(title: ProductStrings.stockRate),
        Text(
          ProductStrings.conversion(
            widget.unit!.name,
            widget.unit!.rate,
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
    if (unit != null &&
        name == unit.name &&
        price == num.tryParse(unit.price) &&
        barcode == unit.barcode) {
      return;
    }
    await submit(
      () => unit == null
          ? products.addUnit(
              widget.product,
              name,
              price!,
              barcode,
              int.parse(_rate.text),
            )
          : products.saveUnit(widget.product, unit, name, price!, barcode),
      (product) => Navigator.of(context).pop(product),
    );
  }
}
