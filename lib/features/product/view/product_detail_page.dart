import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_widgets.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/view/edit_product_page.dart';
import 'package:mini_mart_flutter/features/product/view/edit_unit_page.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({
    super.key,
    required this.products,
    required this.product,
  });

  final ProductController products;
  final Product product;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends BaseProductForm<ProductDetailPage> {
  late var _product = widget.product;
  @override
  ProductController get products => widget.products;

  @override
  Widget build(BuildContext context) {
    return ManagerProductScaffold(
      title: ProductStrings.detail,
      trailing: !products.canManage
          ? null
          : ManagerPrimaryButton(
              label: ProductStrings.edit,
              compact: true,
              onPressed: saving ? null : _openEditProduct,
            ),
      children: [
        _buildSummaryCard(),
        _buildUnitsCard(),
        if (products.canManage) ...[
          _buildManagerBatchActions(),
          ManagerDangerButton(
            label: ProductStrings.stopBusiness,
            onPressed: saving ? null : _confirmDeactivation,
          ),
        ],
      ],
    );
  }

  Widget _buildSummaryCard() {
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 4,
            children: [
              _badge(
                _product.sku,
                BaseColor.tetCreamSurface,
                BaseColor.tetCrimsonText,
              ),
              _badge(
                ProductStrings.selling,
                const Color(0xFFECFDF5),
                const Color(0xFF047857),
              ),
            ],
          ),
          Text(
            _product.name,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: BaseColor.tetInk,
            ),
          ),
          if (products.canManage)
            ..._stockFields()
          else
            _infoRow(ProductStrings.baseUnit, _product.baseUnit),
        ],
      ),
    );
  }

  List<Widget> _stockFields() {
    final stock = _product.availableBaseQty;
    final stockText = stock == null
        ? ProductStrings.emptyValue
        : '$stock ${_product.baseUnit}';
    return [
      _infoRow(
        ProductStrings.availableStock,
        stockText,
        valueColor: BaseColor.tetCrimsonText,
      ),
      _infoRow(
        ProductStrings.lowStockThreshold,
        '${_product.threshold} ${_product.baseUnit}',
      ),
    ];
  }

  Widget _buildUnitsCard() {
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            ProductStrings.units,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: BaseColor.tetInk,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _product.units.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: BaseColor.tetGoldBorder),
            _buildUnitRow(_product.units[i]),
          ],
          if (products.canManage) ...[
            const SizedBox(height: 12),
            ManagerSecondaryButton(
              label: ProductStrings.addUnit,
              onPressed: saving ? null : () => _editUnit(null),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUnitRow(ProductUnit unit) {
    final price =
        '${ProductInput.displayMoney(unit.price)} ${ProductStrings.currency}';
    final rateLabel = unit.rate == 1
        ? ProductStrings.baseUnitShort
        : '${unit.rate} ${_product.baseUnit}';
    return InkWell(
      onTap: !products.canManage || saving ? null : () => _editUnit(unit),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(child: _unitDescription(unit, rateLabel)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                price,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: BaseColor.tetCrimsonText,
                ),
              ),
            ),
            if (products.canManage) ...[
              const SizedBox(width: 4),
              const ManagerSvgIcon(
                StringIcon.icChevronRight,
                size: 18,
                color: BaseColor.tetNavMuted,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _unitDescription(ProductUnit unit, String rateLabel) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 3,
    children: [
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            unit.name,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: BaseColor.tetInk,
            ),
          ),
          Text(
            ' · $rateLabel',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: BaseColor.tetMuted,
            ),
          ),
        ],
      ),
      Text(
        unit.barcode ?? ProductStrings.noBarcode,
        style: const TextStyle(fontSize: 13, color: BaseColor.tetMuted),
      ),
    ],
  );

  Widget _buildManagerBatchActions() {
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: ManagerSecondaryButton(
            label: ProductStrings.viewBatches,
            onPressed: saving
                ? null
                : () => Get.toNamed<void>(AppPages.inventory),
          ),
        ),
        Expanded(
          child: ManagerPrimaryButton(
            label: ProductStrings.importMoreBatch,
            onPressed: saving ? null : _openImportBatch,
          ),
        ),
      ],
    );
  }

  Future<void> _openImportBatch() async {
    final batchId = await Get.toNamed<Object?>(AppPages.inventoryImport);
    if (!mounted || batchId is! int) return;
    BaseSnackBar.success(context, '${ProductStrings.imported} #$batchId');
  }

  Widget _badge(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }

  Widget _infoRow(String label, String value, {Color? valueColor}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, color: BaseColor.tetMuted),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: valueColor ?? BaseColor.tetInk,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openEditProduct() async {
    if (!products.canManage || !products.hasSession) return;
    final updated = await Navigator.of(context).push<Product>(
      MaterialPageRoute(
        builder: (_) => EditProductPage(products: products, product: _product),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() => _product = updated);
    BaseSnackBar.success(context, ProductStrings.saved);
  }

  Future<void> _editUnit(ProductUnit? unit) async {
    if (!products.canManage || !products.hasSession) return;
    final updated = await Navigator.of(context).push<Product>(
      MaterialPageRoute(
        builder: (_) =>
            EditUnitPage(products: products, product: _product, unit: unit),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() => _product = updated);
    BaseSnackBar.success(context, ProductStrings.unitSaved);
  }

  Future<void> _confirmDeactivation() async {
    final accepted = await confirmDeactivate(context, _product);
    if (!mounted || !accepted) return;
    await submit(
      () => products.deactivate(_product),
      (_) => Navigator.of(context).pop(true),
      validate: false,
    );
  }
}
