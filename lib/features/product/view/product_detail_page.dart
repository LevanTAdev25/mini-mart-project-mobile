import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/view/edit_unit_page.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';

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
  late final _name = TextEditingController(text: _product.name);
  late final _threshold = TextEditingController(
    text: _product.threshold.toString(),
  );
  late final _sku = TextEditingController(text: _product.sku);

  @override
  ProductController get products => widget.products;

  @override
  void dispose() {
    _name.dispose();
    _sku.dispose();
    _threshold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => formPage(
    title: ProductStrings.detail,
    action: ProductStrings.saveDetails,
    showFooter: products.canManage,
    onSubmit: _save,
    fields: [
      ProductHeading(
        eyebrow: ProductStrings.detailEyebrow,
        title: _product.name,
        subtitle: '${ProductStrings.baseUnit} · ${_product.baseUnit}',
      ),
      ..._detailFields(),
      _status(),
      const ProductSection(title: ProductStrings.units),
      for (final unit in _product.units) _buildUnit(unit),
      if (products.canManage) ...[
        FilledButton.tonalIcon(
          onPressed: saving ? null : () => _editUnit(null),
          icon: const Icon(Icons.add),
          label: const Text(ProductStrings.addUnit),
        ),
        StockThresholdPanel(_threshold),
      ],
    ],
  );

  List<Widget> _detailFields() {
    if (products.canManage) {
      return [
        ProductField(
          label: ProductStrings.name,
          controller: _name,
          validator: ProductInput.requiredText,
        ),
        ProductField(
          label: ProductStrings.sku,
          controller: _sku,
          validator: ProductInput.requiredText,
        ),
      ];
    }
    return [
      ProductPanel(child: Text('${ProductStrings.name} · ${_product.name}')),
      ProductPanel(child: Text('${ProductStrings.sku} · ${_product.sku}')),
    ];
  }

  Widget _status() => ProductPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BaseSpacing.space4,
      children: [
        Row(
          children: [
            const Expanded(child: ProductSection(title: ProductStrings.status)),
            Chip(
              label: const Text(ProductStrings.active),
              backgroundColor: BaseColor.lime,
              visualDensity: VisualDensity.compact,
              side: BorderSide.none,
            ),
          ],
        ),
        if (products.canManage) ...[
          const Text(ProductStrings.deactivateHint),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: _confirmDeactivation,
            child: const Text(ProductStrings.deactivate),
          ),
        ],
      ],
    ),
  );

  Widget _buildUnit(ProductUnit unit) {
    final price = ProductInput.displayMoney(unit.price);
    return Card(
      margin: EdgeInsets.zero,
      color: BaseColor.surface,
      child: ListTile(
        title: Text(unit.name),
        subtitle: Text(
          '$price ${ProductStrings.currency} · ${unit.barcode ?? ProductStrings.noBarcode}',
        ),
        trailing: products.canManage
            ? const Icon(Icons.chevron_right, color: BaseColor.primary)
            : null,
        onTap: products.canManage ? () => _editUnit(unit) : null,
      ),
    );
  }

  Future<void> _editUnit(ProductUnit? unit) async {
    if (!products.hasSession) return;
    final updated = await Navigator.of(context).push<Product>(
      MaterialPageRoute(
        builder: (_) =>
            EditUnitPage(products: products, product: _product, unit: unit),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() => _product = updated);
    showProductMessage(context, ProductStrings.unitSaved);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final sku = _sku.text.trim();
    final threshold = int.tryParse(_threshold.text);
    if (name == _product.name &&
        sku == _product.sku &&
        threshold == _product.threshold) {
      return;
    }
    await submit(() => products.saveDetails(_product, name, sku, threshold!), (
      updated,
    ) {
      setState(() => _product = updated);
      showProductMessage(context, ProductStrings.saved);
    });
  }

  Future<void> _confirmDeactivation() async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(ProductStrings.deactivate),
        content: const Text(ProductStrings.deactivateHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(ProductStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(ProductStrings.deactivate),
          ),
        ],
      ),
    );
    if (!mounted || accepted != true) return;
    await submit(
      () => products.deactivate(_product),
      (_) => Navigator.of(context).pop(true),
      validate: false,
    );
  }
}
