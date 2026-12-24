import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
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
    final customUnits = products.access == DashboardAccess.admin;
    return Form(
      key: formKey,
      child: ManagerProductScaffold(
        title: ProductStrings.createProduct,
        children: [
          _infoCard(),
          if (!customUnits) _firstUnit(_units.first),
          for (final unit in _units.skip(customUnits ? 0 : 1)) _unitCard(unit),
          if (customUnits)
            ManagerSecondaryButton(
              label: ProductStrings.addUnit,
              onPressed: saving
                  ? null
                  : () => setState(() => _units.add(_UnitFields())),
            ),
          if (error case final message?)
            Text(
              message,
              style: BaseTextStyles.caption.copyWith(
                color: BaseColor.tetRedIcon,
              ),
            ),
          ManagerPrimaryButton(
            label: ProductStrings.createProduct,
            onPressed: saving
                ? null
                : customUnits
                ? _create
                : _createWithBaseUnit,
          ),
        ],
      ),
    );
  }

  Widget _infoCard() {
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          const Text(
            ProductStrings.createTitle,
            style: BaseTextStyles.sectionTitle,
          ),
          ManagerProductField(
            label: ProductStrings.name,
            controller: _name,
            hintText: ProductStrings.nameHint,
            validator: ProductInput.requiredText,
          ),
          _identifiers(),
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

  Widget _firstUnit(_UnitFields unit) {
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
                style: BaseTextStyles.sectionTitle,
              ),
              _conversionLabel(baseText),
              _barcodeField(unit),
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

  Widget _identifiers() => Row(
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
          validator: products.access == DashboardAccess.admin
              ? ProductInput.requiredText
              : ProductInput.unitName,
        ),
      ),
    ],
  );

  Widget _conversionLabel(String baseText) => Row(
    children: [
      Expanded(
        child: Text(
          ProductStrings.conversionLabel,
          style: BaseTextStyles.body.copyWith(color: BaseColor.tetMuted),
        ),
      ),
      Flexible(
        child: Text(
          ProductStrings.unitConversionShort(baseText),
          style: BaseTextStyles.itemTitle.copyWith(
            color: BaseColor.tetCrimsonText,
          ),
        ),
      ),
    ],
  );

  Widget _unitCard(_UnitFields unit) {
    return ManagerProductCard(
      key: ObjectKey(unit),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          _unitHeader(unit),
          ManagerProductField(
            label: ProductStrings.unitName,
            controller: unit.name,
            hintText: ProductStrings.unitNameHint,
            validator: ProductInput.requiredText,
          ),
          ManagerProductField(
            label: ProductStrings.rate,
            controller: unit.rate,
            hintText: ProductStrings.rateHint,
            validator: ProductInput.positiveInt,
            keyboardType: TextInputType.number,
          ),
          _barcodeField(unit),
          ManagerProductField(
            label: ProductStrings.price,
            controller: unit.price,
            hintText: ProductStrings.priceHint,
            validator: ProductInput.money,
            inputFormatters: const [BaseMoneyInputFormatter()],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          UnitPreview(name: unit.name, rate: unit.rate, baseController: _base),
        ],
      ),
    );
  }

  Widget _unitHeader(_UnitFields unit) => Row(
    children: [
      const Expanded(
        child: Text(ProductStrings.units, style: BaseTextStyles.itemTitle),
      ),
      if (_units.length > 1)
        IconButton(
          tooltip: ProductStrings.removeUnit,
          onPressed: saving ? null : () => _remove(unit),
          icon: const Icon(Icons.remove_circle_outline),
        ),
    ],
  );

  Widget _barcodeField(_UnitFields unit) => ManagerProductField(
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
  );

  Future<void> _createWithBaseUnit() {
    if (_units.first.name.text.trim().isEmpty) {
      _units.first.name.text = _base.text.trim();
    }
    _units.first.rate.text = '1';
    return _confirmCreate();
  }

  Future<void> _confirmCreate() async {
    if (saving || !(formKey.currentState?.validate() ?? false)) return;
    final accepted = await showBaseConfirm(
      context,
      title: ConfirmStrings.createProductTitle,
      icon: Icons.add_box_outlined,
      details: [(ConfirmStrings.product, _name.text.trim())],
    );
    if (accepted && mounted) await _create();
  }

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
