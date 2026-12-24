import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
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
    final isNew = widget.unit == null;
    return Form(
      key: formKey,
      child: ManagerProductScaffold(
        title: isNew ? ProductStrings.addUnit : ProductStrings.editUnit,
        children: [
          _buildProductHeader(),
          _buildUnitForm(isNew: isNew),
          const ManagerNoticeBanner(message: ProductStrings.editUnitNotice),
          if (error case final message?)
            Text(
              message,
              style: BaseTextStyles.caption.copyWith(
                color: BaseColor.tetRedIcon,
              ),
            ),
          ManagerPrimaryButton(
            label: ProductStrings.saveUnit,
            onPressed: saving ? null : _save,
          ),
          ManagerSecondaryButton(
            muted: true,
            label: ProductStrings.cancel,
            onPressed: saving ? null : () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildProductHeader() {
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(widget.product.name, style: BaseTextStyles.sectionTitle),
          Text(
            ProductStrings.baseUnitSummary(
              widget.product.sku,
              widget.product.baseUnit,
            ),
            style: BaseTextStyles.caption,
          ),
        ],
      ),
    );
  }

  Widget _buildUnitForm({required bool isNew}) {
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
            _conversion(),
          _barcodeField(),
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

  Widget _conversion() => Row(
    children: [
      Expanded(
        child: Text(
          ProductStrings.rate,
          style: BaseTextStyles.body.copyWith(color: BaseColor.tetMuted),
        ),
      ),
      Text(
        '${widget.unit!.rate} ${widget.product.baseUnit}',
        style: BaseTextStyles.itemTitle.copyWith(
          color: BaseColor.tetCrimsonText,
        ),
      ),
    ],
  );

  Widget _barcodeField() => ValueListenableBuilder<TextEditingValue>(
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

  Future<bool> _confirmUnit(String name) => showBaseConfirm(
    context,
    title: widget.unit == null
        ? ConfirmStrings.addUnitTitle
        : ConfirmStrings.saveUnitTitle,
    icon: Icons.sell_outlined,
    details: [
      (ConfirmStrings.product, widget.product.name),
      (name, _price.text.trim()),
    ],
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
    if (!(formKey.currentState?.validate() ?? false)) return;
    if (!await _confirmUnit(name) || !mounted) return;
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
