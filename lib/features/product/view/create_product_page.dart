import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_widgets.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/product/view/product_scanner_page.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class CreateProductPage extends StatefulWidget {
  const CreateProductPage({super.key, required this.products});

  final ProductController products;

  @override
  State<CreateProductPage> createState() => _CreateProductPageState();
}

class _CreateProductPageState extends BaseProductForm<CreateProductPage> {
  final _name = TextEditingController();
  final _threshold = TextEditingController(text: '0');
  final _sku = TextEditingController();
  final _base = TextEditingController();
  final _units = [_UnitFields()];

  @override
  ProductController get products => widget.products;

  @override
  void dispose() {
    _name.dispose();
    _sku.dispose();
    _threshold.dispose();
    _base.dispose();
    for (final unit in _units) {
      unit.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (products.access == DashboardAccess.manager) {
      return _buildManagerCreate(context);
    }
    return formPage(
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
        StockThresholdPanel(_threshold),
      ],
    );
  }

  Widget _buildManagerCreate(BuildContext context) {
    return Form(
      key: formKey,
      child: ManagerProductScaffold(
        title: ProductStrings.createProduct,
        children: [
          _buildManagerInfoCard(),
          _buildManagerFirstUnitCard(_units.first),
          for (var i = 1; i < _units.length; i++)
            _buildManagerExtraUnitCard(_units[i]),
          if (error case final message?)
            Text(
              message,
              style: const TextStyle(color: BaseColor.tetRedIcon, fontSize: 13),
            ),
          ManagerPrimaryButton(
            label: ProductStrings.createProduct,
            onPressed: saving ? null : _createManager,
          ),
        ],
      ),
    );
  }

  Widget _buildManagerInfoCard() {
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          const Text(
            ProductStrings.createTitle,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: BaseColor.tetInk,
            ),
          ),
          ManagerProductField(
            label: ProductStrings.name,
            controller: _name,
            hintText: ProductStrings.nameHint,
            validator: ProductInput.requiredText,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Expanded(
                child: ManagerProductField(
                  label: ProductStrings.skuLabel,
                  controller: _sku,
                  hintText: ProductStrings.skuHint,
                  validator: ProductInput.requiredText,
                ),
              ),
              Expanded(
                child: ManagerProductField(
                  label: ProductStrings.baseUnit,
                  controller: _base,
                  hintText: ProductStrings.baseUnitHint,
                  validator: ProductInput.unitName,
                ),
              ),
            ],
          ),
          ManagerProductField(
            label: ProductStrings.alertWhenStockAtOrBelow,
            controller: _threshold,
            hintText: ProductStrings.thresholdHint,
            validator: ProductInput.threshold,
            keyboardType: TextInputType.number,
          ),
        ],
      ),
    );
  }

  Widget _buildManagerFirstUnitCard(_UnitFields unit) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _base,
      builder: (_, value, _) {
        final baseText = value.text.trim();
        return ManagerProductCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              const Text(
                ProductStrings.firstSellingUnit,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: BaseColor.tetInk,
                ),
              ),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      ProductStrings.conversionLabel,
                      style: TextStyle(fontSize: 14, color: BaseColor.tetMuted),
                    ),
                  ),
                  Text(
                    ProductStrings.unitConversionShort(baseText),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: BaseColor.tetCrimsonText,
                    ),
                  ),
                ],
              ),
              ManagerProductField(
                label: ProductStrings.barcodeLabel,
                controller: unit.barcode,
                hintText: ProductStrings.barcodeScanHint,
                suffixIcon: IconButton(
                  tooltip: ProductStrings.scan,
                  onPressed: saving ? null : () => _scan(unit),
                  icon: const ManagerSvgIcon(
                    StringIcon.icScan,
                    size: 20,
                    color: BaseColor.tetCrimsonText,
                  ),
                ),
              ),
              ManagerProductField(
                label: ProductStrings.pricePerUnit(baseText),
                controller: unit.price,
                hintText: ProductStrings.priceHint,
                validator: ProductInput.money,
                inputFormatters: const [BaseMoneyInputFormatter()],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildManagerExtraUnitCard(_UnitFields unit) {
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  ProductStrings.units,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: BaseColor.tetInk,
                  ),
                ),
              ),
              IconButton(
                tooltip: ProductStrings.removeUnit,
                onPressed: saving ? null : () => _remove(unit),
                icon: const Icon(Icons.remove_circle_outline),
              ),
            ],
          ),
          ManagerProductField(
            label: ProductStrings.unitName,
            controller: unit.name,
            hintText: ProductStrings.unitNameHint,
            validator: ProductInput.unitName,
          ),
          ManagerProductField(
            label: ProductStrings.rate,
            controller: unit.rate,
            hintText: ProductStrings.rateHint,
            validator: ProductInput.positiveInt,
            keyboardType: TextInputType.number,
          ),
          ManagerProductField(
            label: ProductStrings.price,
            controller: unit.price,
            hintText: ProductStrings.priceHint,
            validator: ProductInput.money,
            inputFormatters: const [BaseMoneyInputFormatter()],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ],
      ),
    );
  }

  Future<void> _createManager() {
    if (_units.first.name.text.trim().isEmpty) {
      _units.first.name.text = _base.text.trim();
    }
    _units.first.rate.text = '1';
    return _create();
  }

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
        UnitPreview(name: unit.name, rate: unit.rate, baseController: _base),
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
        inputFormatters: const [BaseMoneyInputFormatter()],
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
      BaseSnackBar.error(context, ProductStrings.scanError);
      return;
    }
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ProductScannerPage()),
    );
    if (!mounted || code == null || !_units.contains(unit)) return;
    unit.barcode.text = code;
  }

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
      threshold: int.parse(_threshold.text),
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
