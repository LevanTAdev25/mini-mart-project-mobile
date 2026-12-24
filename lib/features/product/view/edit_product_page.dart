import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';

class EditProductPage extends StatefulWidget {
  const EditProductPage({
    super.key,
    required this.products,
    required this.product,
  });

  final ProductController products;
  final Product product;

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends BaseProductForm<EditProductPage> {
  late final _name = TextEditingController(text: widget.product.name);
  late final _sku = TextEditingController(text: widget.product.sku);
  late final _threshold = TextEditingController(
    text: widget.product.threshold.toString(),
  );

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
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: ManagerProductScaffold(
        title: ProductStrings.editProduct,
        children: [
          _buildFormCard(),
          const ManagerNoticeBanner(message: ProductStrings.editProductNotice),
          if (error case final message?)
            Text(
              message,
              style: const TextStyle(color: BaseColor.tetRedIcon, fontSize: 13),
            ),
          ManagerPrimaryButton(
            label: ProductStrings.saveChanges,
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

  Widget _buildFormCard() {
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          ManagerProductField(
            label: ProductStrings.name,
            controller: _name,
            hintText: ProductStrings.nameHint,
            validator: ProductInput.requiredText,
          ),
          ManagerProductField(
            label: ProductStrings.skuLabel,
            controller: _sku,
            hintText: ProductStrings.skuHint,
            validator: ProductInput.requiredText,
          ),
          ManagerProductField(
            label: ProductStrings.thresholdWithUnit(widget.product.baseUnit),
            controller: _threshold,
            hintText: ProductStrings.thresholdHint,
            validator: ProductInput.threshold,
            keyboardType: TextInputType.number,
          ),
          const Divider(height: 1, color: BaseColor.tetGoldBorder),
          Row(
            children: [
              const Expanded(
                child: Text(
                  ProductStrings.baseUnit,
                  style: TextStyle(fontSize: 14, color: BaseColor.tetMuted),
                ),
              ),
              Text(
                widget.product.baseUnit,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: BaseColor.tetInk,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final sku = _sku.text.trim();
    final threshold = int.tryParse(_threshold.text.trim());
    if (name == widget.product.name &&
        sku == widget.product.sku &&
        threshold == widget.product.threshold) {
      Navigator.of(context).pop();
      return;
    }
    await submit(
      () => products.saveDetails(widget.product, name, sku, threshold!),
      (updated) => Navigator.of(context).pop(updated),
    );
  }
}
