import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';

class InventoryImportPage extends StatefulWidget {
  const InventoryImportPage({super.key});

  @override
  State<InventoryImportPage> createState() => _InventoryImportPageState();
}

class _InventoryImportPageState extends BaseProductForm<InventoryImportPage> {
  final _code = TextEditingController();
  final _qty = TextEditingController();
  final _price = TextEditingController();
  Product? _selected;
  DateTime? _production;
  DateTime? _expiry;

  @override
  final products = Get.find<ProductController>(tag: AppPages.inventoryImport);

  @override
  void dispose() {
    _code.dispose();
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Obx(_buildPage);

  Widget _buildPage() {
    final loading = products.isShowLoading.value;
    final failure = products.loadError.value;
    final available = products.products.toList(growable: false);
    return formPage(
      title: ProductStrings.importPage,
      action: ProductStrings.confirmImport,
      actionIcon: Icons.arrow_forward_rounded,
      canSave: !loading && failure == null && available.isNotEmpty,
      onSubmit: _import,
      fields: [
        const ProductHeading(
          eyebrow: ProductStrings.importEyebrow,
          title: ProductStrings.importTitle,
          subtitle: ProductStrings.importHint,
        ),
        if (loading)
          BaseWidget.buildLoading()
        else if (failure != null)
          _loadFailure(failure)
        else if (available.isEmpty)
          const Text(ProductStrings.empty)
        else
          ..._fields(available),
      ],
    );
  }

  Widget _loadFailure(String failure) => ProductPanel(
    child: Column(
      children: [
        Text(failure),
        BaseButton.action(
          role: BaseButtonRole.text,
          onPressed: products.load,
          child: const Text(ProductStrings.retry),
        ),
      ],
    ),
  );

  List<Widget> _fields(List<Product> available) => [
    _productChoice(available),
    ProductField(
      label: ProductStrings.batchCode,
      controller: _code,
      validator: ProductInput.batchCode,
    ),
    _stockFields(),
    const ProductSection(
      title: ProductStrings.packagingDates,
      trailing: ProductStrings.optional,
    ),
    ProductFields(
      children: [
        _dateField(
          ProductStrings.productionDate,
          _production,
          (date) => _production = date,
        ),
        _dateField(
          ProductStrings.expiryDate,
          _expiry,
          (date) => _expiry = date,
        ),
      ],
    ),
    if (_selected case final product?)
      ProductPanel(
        color: BaseColor.lavender,
        child: Text('${ProductStrings.quantityHint} · ${product.baseUnit}'),
      ),
  ];

  Widget _stockFields() => ProductFields(
    children: [
      ProductField(
        label: _quantityLabel(),
        controller: _qty,
        validator: ProductInput.positiveInt,
        keyboardType: TextInputType.number,
      ),
      ProductField(
        label: ProductStrings.importPrice,
        controller: _price,
        validator: ProductInput.money,
        inputFormatters: const [BaseMoneyInputFormatter()],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
    ],
  );

  Widget _productChoice(List<Product> available) =>
      DropdownButtonFormField<Product>(
        initialValue: _selected,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: ProductStrings.chooseProduct,
          fillColor: BaseColor.lime,
          prefixIcon: Icon(Icons.inventory_2_outlined),
        ),
        items: [
          for (final product in available)
            DropdownMenuItem(
              value: product,
              child: Text(
                '${product.name} · ${product.sku}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (product) => setState(() => _selected = product),
        validator: (product) =>
            product == null ? ProductStrings.chooseProduct : null,
      );

  String _quantityLabel() {
    final product = _selected;
    if (product == null) return ProductStrings.quantity;
    return '${ProductStrings.quantity} (${product.baseUnit})';
  }

  Widget _dateField(
    String label,
    DateTime? date,
    ValueChanged<DateTime?> update,
  ) => InputDecorator(
    decoration: InputDecoration(labelText: label),
    child: Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () => _pick(date, update),
            child: Text(
              date == null
                  ? ProductStrings.emptyValue
                  : ProductInput.displayDate(date),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
        BaseButton.action(
          role: BaseButtonRole.icon,
          tooltip: date == null ? label : ProductStrings.clearDate,
          onPressed: date == null
              ? () => _pick(date, update)
              : () => setState(() => update(null)),
          icon: Icon(
            date == null ? Icons.calendar_today_outlined : Icons.close,
            size: 20,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(
            width: BaseButtonSize.icon,
            height: BaseButtonSize.icon,
          ),
        ),
      ],
    ),
  );

  Future<void> _pick(DateTime? date, ValueChanged<DateTime?> update) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
    );
    if (mounted && picked != null) setState(() => update(picked));
  }

  Future<void> _import() async {
    final production = _production;
    final expiry = _expiry;
    if (!ProductInput.validExpiry(expiry, DateTime.now())) {
      setState(() => error = ProductStrings.expiryPast);
      return;
    }
    if (production != null && expiry != null && production.isAfter(expiry)) {
      setState(() => error = ProductStrings.dateOrder);
      return;
    }
    await submit(
      () => products.importBatch(
        product: _selected!,
        code: _code.text.trim(),
        quantity: int.parse(_qty.text.trim()),
        price: ProductInput.parseMoney(_price.text)!,
        production: production,
        expiry: expiry,
      ),
      (batchId) => Navigator.of(context).pop(batchId),
      fallback: ProductStrings.importingError,
    );
  }
}
