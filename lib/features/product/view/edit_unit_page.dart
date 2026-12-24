import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_widgets.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/product/view/product_scanner_page.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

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
  Widget build(BuildContext context) {
    if (products.access == DashboardAccess.manager) {
      return _buildManagerEditUnit(context);
    }
    return formPage(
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
  }

  Widget _buildManagerEditUnit(BuildContext context) {
    final isNew = widget.unit == null;
    return Form(
      key: formKey,
      child: ManagerProductScaffold(
        title: isNew ? ProductStrings.addUnit : ProductStrings.editUnit,
        children: [
          _buildManagerProductHeader(),
          _buildManagerUnitForm(isNew: isNew),
          const ManagerNoticeBanner(message: ProductStrings.editUnitNotice),
          if (error case final message?)
            Text(
              message,
              style: const TextStyle(color: BaseColor.tetRedIcon, fontSize: 13),
            ),
          ManagerPrimaryButton(
            label: ProductStrings.saveUnit,
            onPressed: saving ? null : _save,
          ),
          ManagerSecondaryButton(
            label: ProductStrings.cancel,
            onPressed: saving ? null : () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildManagerProductHeader() {
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            widget.product.name,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: BaseColor.tetInk,
            ),
          ),
          Text(
            ProductStrings.baseUnitSummary(
              widget.product.sku,
              widget.product.baseUnit,
            ),
            style: const TextStyle(fontSize: 13, color: BaseColor.tetMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildManagerUnitForm({required bool isNew}) {
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          ManagerProductField(
            label: ProductStrings.units,
            controller: _name,
            hintText: ProductStrings.unitNameHint,
            validator: ProductInput.unitName,
          ),
          if (isNew)
            ManagerProductField(
              label: ProductStrings.rate,
              controller: _rate,
              hintText: ProductStrings.rateHint,
              validator: ProductInput.positiveInt,
              keyboardType: TextInputType.number,
            )
          else
            Row(
              children: [
                const Expanded(
                  child: Text(
                    ProductStrings.rate,
                    style: TextStyle(fontSize: 14, color: BaseColor.tetMuted),
                  ),
                ),
                Text(
                  '${widget.unit!.rate} ${widget.product.baseUnit}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: BaseColor.tetCrimsonText,
                  ),
                ),
              ],
            ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _barcode,
            builder: (_, value, _) => ManagerProductField(
              label: ProductStrings.barcodeLabel,
              controller: _barcode,
              hintText: ProductStrings.barcodeScanHint,
              suffixIcon: value.text.isEmpty
                  ? IconButton(
                      tooltip: ProductStrings.scan,
                      onPressed: saving ? null : _scan,
                      icon: const ManagerSvgIcon(
                        StringIcon.icScan,
                        size: 20,
                        color: BaseColor.tetCrimsonText,
                      ),
                    )
                  : IconButton(
                      tooltip: ProductStrings.removeBarcode,
                      onPressed: saving ? null : _barcode.clear,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: BaseColor.tetMuted,
                      ),
                    ),
            ),
          ),
          ManagerProductField(
            label: ProductStrings.sellingPrice,
            controller: _price,
            hintText: ProductStrings.priceHint,
            validator: ProductInput.money,
            inputFormatters: const [BaseMoneyInputFormatter()],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ],
      ),
    );
  }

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
              inputFormatters: const [BaseMoneyInputFormatter()],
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

  Future<void> _scan() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!ProductScannerPage.supported) {
      BaseSnackBar.error(context, ProductStrings.scanError);
      return;
    }
    final code = await Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(builder: (_) => const ProductScannerPage()),
    );
    if (!mounted || code == null) return;
    _barcode.text = code;
  }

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
