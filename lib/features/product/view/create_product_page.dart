import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/view/product_scanner_page.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';

class CreateProductPage extends StatefulWidget {
  const CreateProductPage({super.key, required this.products});

  final ProductController products;

  @override
  State<CreateProductPage> createState() => _CreateProductPageState();
}

class _CreateProductPageState extends BaseProductForm<CreateProductPage> {
  final _name = TextEditingController();
  final _sku = TextEditingController();
  final _base = TextEditingController();
  final _units = [_UnitFields()];

  @override
  ProductController get products => widget.products;

  @override
  void dispose() {
    _name.dispose();
    _sku.dispose();
    _base.dispose();
    for (final unit in _units) {
      unit.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => formPage(
    title: ProductStrings.add,
    action: ProductStrings.save,
    actionIcon: Icons.arrow_forward_rounded,
    onSubmit: _create,
    fields: [
      const ProductHeading(
        eyebrow: ProductStrings.createEyebrow,
        title: ProductStrings.createTitle,
        subtitle: ProductStrings.createHint,
      ),
      ProductField(
        label: ProductStrings.name,
        controller: _name,
        validator: ProductInput.requiredText,
      ),
      _productIdentifiers(),
      ProductSection(
        title: ProductStrings.units,
        trailing: _units.length.toString().padLeft(2, '0'),
      ),
      for (final unit in _units) _unitPanel(unit),
      OutlinedButton.icon(
        onPressed: saving
            ? null
            : () => setState(() => _units.add(_UnitFields())),
        icon: const Icon(Icons.add),
        label: const Text(ProductStrings.addUnit),
      ),
    ],
  );

  Widget _productIdentifiers() => ProductFields(
    children: [
      ProductField(
        label: ProductStrings.sku,
        controller: _sku,
        validator: ProductInput.requiredText,
      ),
      ProductField(
        label: ProductStrings.baseUnit,
        controller: _base,
        validator: ProductInput.requiredText,
      ),
    ],
  );

  Widget _unitPanel(_UnitFields unit) => ProductPanel(
    key: ObjectKey(unit),
    color: BaseColor.lavender,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space8,
      children: [
        if (_units.length > 1)
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              tooltip: ProductStrings.removeUnit,
              onPressed: saving ? null : () => _remove(unit),
              icon: const Icon(Icons.remove_circle_outline),
            ),
          ),
        _unitIdentity(unit),
        _unitPrice(unit),
        _conversionPreview(unit),
      ],
    ),
  );

  Widget _unitIdentity(_UnitFields unit) => ProductFields(
    children: [
      ProductField(
        label: ProductStrings.unitName,
        controller: unit.name,
        validator: ProductInput.requiredText,
      ),
      ProductField(
        label: ProductStrings.rate,
        controller: unit.rate,
        validator: ProductInput.positiveInt,
        keyboardType: TextInputType.number,
      ),
    ],
  );

  Widget _unitPrice(_UnitFields unit) => ProductFields(
    children: [
      ProductField(
        label: ProductStrings.price,
        controller: unit.price,
        validator: ProductInput.money,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      ProductField(
        label: ProductStrings.barcode,
        controller: unit.barcode,
        suffixIcon: IconButton(
          tooltip: ProductStrings.scan,
          onPressed: saving ? null : () => _scan(unit),
          icon: const Icon(Icons.qr_code_scanner),
        ),
      ),
    ],
  );

  Future<void> _scan(_UnitFields unit) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!ProductScannerPage.supported) {
      showProductMessage(context, ProductStrings.scanError);
      return;
    }
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ProductScannerPage()),
    );
    if (!mounted || code == null || !_units.contains(unit)) return;
    unit.barcode.text = code;
  }

  Widget _conversionPreview(_UnitFields unit) => ListenableBuilder(
    listenable: Listenable.merge([unit.name, unit.rate, _base]),
    builder: (context, _) {
      final name = unit.name.text.trim();
      final base = _base.text.trim();
      final rate = int.tryParse(unit.rate.text.trim());
      if (name.isEmpty || base.isEmpty || rate == null || rate < 1) {
        return const SizedBox.shrink();
      }
      return Text(
        ProductStrings.conversion(name, rate, base),
        style: Theme.of(context).textTheme.bodySmall,
      );
    },
  );

  void _remove(_UnitFields unit) {
    setState(() => _units.remove(unit));
    WidgetsBinding.instance.addPostFrameCallback((_) => unit.dispose());
  }

  Future<void> _create() => submit(
    () => products.createOrRestore(
      _name.text.trim(),
      _sku.text.trim(),
      _base.text.trim(),
      [for (final unit in _units) unit.toJson()],
      (product) => mounted
          ? confirmRestore(context, product, duplicate: true)
          : Future.value(false),
    ),
    (restored) => Navigator.of(context).pop(restored),
  );
}

class _UnitFields {
  final name = TextEditingController();
  final rate = TextEditingController(text: '1');
  final price = TextEditingController();
  final barcode = TextEditingController();

  Map<String, Object?> toJson() => {
    'unit_name': name.text.trim(),
    'conversion_rate': int.parse(rate.text.trim()),
    'price': ProductInput.parseMoney(price.text)!,
    'barcode': ProductInput.optionalText(barcode.text),
  };

  void dispose() {
    name.dispose();
    rate.dispose();
    price.dispose();
    barcode.dispose();
  }
}
