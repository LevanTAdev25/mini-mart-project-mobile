import 'package:mini_mart_flutter/base/form/base_dropdown.dart';
import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:mini_mart_flutter/base/widget/base_network_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:mini_mart_flutter/base/responsive/base_adaptive_row.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/inventory/view/batch_flow_widgets.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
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
  late final int? _initialProductId = Get.arguments is int
      ? Get.arguments as int
      : null;
  Product? _selected;
  ProductUnit? _unit;
  DateTime? _production;
  DateTime? _expiry;
  bool _hasExpiry = true;
  bool _appliedInitial = false;
  bool _showProductError = false;
  String? _expiryError;
  String? _conflictingCode;

  @override
  final products = Get.find<ProductController>(tag: AppPages.inventoryImport);

  int get _rate => _unit?.rate ?? 1;

  set _product(Product product) {
    if (_selected?.id == product.id) return;
    _selected = product;
    _unit = product.units.firstWhereOrNull((unit) => unit.rate == 1);
    _conflictingCode = null;
    _price.clear();
    error = null;
  }

  @override
  void initState() {
    super.initState();
    for (final controller in [_code, _qty, _price]) {
      controller.addListener(_inputChanged);
    }
  }

  @override
  void dispose() {
    for (final controller in [_code, _qty, _price]) {
      controller
        ..removeListener(_inputChanged)
        ..dispose();
    }
    super.dispose();
  }

  void _inputChanged() => setState(() {
    if (_conflictingCode case final code? when code != _code.text.trim()) {
      _conflictingCode = null;
      error = null;
    }
  });

  @override
  Widget build(BuildContext context) => BaseNetworkRefresh(
    controller: products,
    refresh: products.load,
    child: Obx(_buildPage),
  );

  Widget _buildPage() {
    final loading = products.isShowLoading.value;
    final failure = products.loadError.value;
    final available = products.products.toList(growable: false);
    _applyInitialProduct(available);
    return PopScope(
      canPop: !saving,
      child: Form(
        key: formKey,
        child: ManagerProductScaffold(
          title: ProductStrings.newBatch,
          stockStyle: true,
          onBack: _cancel,
          children: [
            if (loading)
              const BatchSkeleton()
            else if (failure != null)
              BatchLoadError(message: failure, retry: products.load)
            else if (available.isEmpty)
              const ManagerProductCard(child: Text(ProductStrings.empty))
            else ...[
              _batchCard(),
              _previewCard(),
              _submitButton(),
            ],
            if (error case final message? when _conflictingCode == null)
              Text(message, style: _errorStyle),
            StockActionButton(
              appearance: BaseButtonAppearance.stockCancel,
              label: ProductStrings.cancel,
              onPressed: _cancel,
            ),
          ],
        ),
      ),
    );
  }

  TextStyle get _errorStyle =>
      BaseTextStyles.caption.copyWith(color: BaseColor.tetRedIcon);

  void _applyInitialProduct(List<Product> available) {
    if (_appliedInitial || _initialProductId == null || available.isEmpty) {
      return;
    }
    final initial = available.firstWhereOrNull(
      (p) => p.id == _initialProductId,
    );
    if (initial != null) {
      _selected = initial;
      _unit = initial.units.firstWhereOrNull((unit) => unit.rate == 1);
    }
    _appliedInitial = true;
  }

  Widget _batchCard() => ManagerProductCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        StockProductTile(
          title: _selected?.name ?? ProductStrings.chooseProduct,
          subtitle: _selected == null
              ? ProductStrings.chooseProductHint
              : '${_selected!.sku} · ${_selected!.baseUnit}',
          onTap: saving ? null : _chooseProduct,
        ),
        if (_showProductError)
          Text(ProductStrings.selectImportProductError, style: _errorStyle),
        BaseAdaptiveRow(
          minWidth: 270,
          spacing: 10,
          children: [
            _unitChoice(),
            ManagerProductField(
              label: ProductStrings.quantity,
              controller: _qty,
              compactStockField: true,
              enabled: !saving,
              hintText: ProductStrings.importQtyHint,
              validator: _validateQuantity,
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        _priceAndCode(),
        if (_conflictingCode != null)
          Text(ProductStrings.duplicateBatchCode, style: _errorStyle),
        _expirySwitch(),
        _dates(),
      ],
    ),
  );

  Widget _priceAndCode() => BaseAdaptiveRow(
    minWidth: 270,
    spacing: 10,
    children: [
      ManagerProductField(
        label: ProductStrings.pricePerImportUnit,
        controller: _price,
        compactStockField: true,
        enabled: !saving,
        stockUnit: ProductStrings.currency,
        hintText: ProductStrings.importPriceHint,
        validator: _validatePrice,
        inputFormatters: const [BaseMoneyInputFormatter()],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      ManagerProductField(
        label: StockStrings.batchCode,
        controller: _code,
        compactStockField: true,
        enabled: !saving,
        hintText: ProductStrings.batchCodeHint,
        validator: ProductInput.batchCode,
      ),
    ],
  );

  Widget _unitChoice() {
    final product = _selected;
    final units = product?.units ?? const <ProductUnit>[];
    final value = _unit?.id ?? (product == null ? null : 0);
    return _ImportField(
      label: ProductStrings.selectImportUnit,
      child: BaseDropdown<int>(
        key: ValueKey('${product?.id}/$value'),
        value: value ?? 0,
        options: {
          if (product == null) 0: ProductStrings.emptyValue,
          if (product != null && !units.any((unit) => unit.rate == 1))
            0: product.baseUnit,
          for (final unit in units) unit.id: unit.name,
        },
        onChanged: saving || product == null
            ? null
            : (id) => setState(() {
                if (id == (_unit?.id ?? 0)) return;
                _unit = units.firstWhereOrNull((unit) => unit.id == id);
                _price.clear();
              }),
      ),
    );
  }

  String? _validateQuantity(String? input) {
    final error =
        ProductInput.requiredText(input) ?? ProductInput.positiveInt(input);
    if (error != null) return error;
    if (int.parse(input!.trim()) > 2147483647 ~/ _rate) {
      return ProductStrings.importQuantityLimit;
    }
    return null;
  }

  String? _validatePrice(String? value) {
    final error = ProductInput.requiredText(value);
    if (error != null) return error;
    final price = ProductInput.parseMoney(value);
    if (price == null) return ProductStrings.invalidMoney;
    return (price * 100).round() % _rate == 0
        ? null
        : ProductStrings.importPricePrecision;
  }

  Widget _expirySwitch() => BaseButton.segmented<bool>(
    values: const [true, false],
    selected: _hasExpiry,
    labelOf: (value) =>
        value ? ProductStrings.datedBatch : ProductStrings.undatedBatch,
    onSelected: saving
        ? null
        : (value) => setState(() {
            _hasExpiry = value;
            if (!value) _expiryError = null;
          }),
  );

  Widget _dates() => BaseAdaptiveRow(
    minWidth: 270,
    spacing: 10,
    children: [
      _dateField(
        ProductStrings.optionalManufacturingDate,
        _production,
        (date) => _production = date,
      ),
      _dateField(
        ProductStrings.expiryDate,
        _hasExpiry ? _expiry : null,
        (date) => _expiry = date,
        enabled: _hasExpiry,
        errorText: _expiryError,
        onTap: _clearExpiryError,
      ),
    ],
  );

  Widget _dateField(
    String label,
    DateTime? date,
    ValueChanged<DateTime?> update, {
    bool enabled = true,
    String? errorText,
    VoidCallback? onTap,
  }) => _ImportField(
    label: label,
    errorText: errorText,
    child: Tooltip(
      message: label,
      child: BaseButton.decorated(
        height: BaseButtonSize.secondary,
        targetHeight: BaseButtonSize.secondary,
        onPressed: !enabled || saving
            ? null
            : () {
                onTap?.call();
                _pick(date, update);
              },
        child: InputDecorator(
          decoration: _fieldDecoration(enabled: enabled),
          child: Text(
            date == null
                ? enabled
                      ? ProductStrings.emptyValue
                      : ProductStrings.noDateValue
                : ProductInput.displayDate(date),
            style: BaseTextStyles.body.copyWith(
              color: date == null ? BaseColor.tetMuted : BaseColor.tetInk,
            ),
          ),
        ),
      ),
    ),
  );

  _ImportPreview? get _preview {
    final product = _selected;
    final count = int.tryParse(_qty.text.trim());
    final price = ProductInput.parseMoney(_price.text);
    if (product == null ||
        count == null ||
        price == null ||
        count < 1 ||
        count > 2147483647 ~/ _rate) {
      return null;
    }
    return _ImportPreview(
      product: product,
      unit: _unit,
      cartons: count,
      unitCents: (price * 100).round(),
    );
  }

  Widget _previewCard() {
    final preview = _preview;
    final unit = preview?.product.baseUnit;
    return _ImportSummary(
      children: [
        BatchMetric(
          ProductStrings.baseImportQuantity,
          preview == null
              ? ProductStrings.emptyValue
              : '+${preview.quantity} $unit',
          color: BaseColor.tetCrimsonText,
        ),
        BatchMetric(
          ProductStrings.baseImportPrice,
          preview == null
              ? ProductStrings.emptyValue
              : '${preview.priceLabel}/$unit',
        ),
        BatchMetric(
          ProductStrings.totalImportPrice,
          preview == null ? ProductStrings.emptyValue : preview.totalLabel,
          emphasize: true,
        ),
        if (preview?.rounded == true)
          Text(ProductStrings.importPricePrecision, style: _errorStyle),
      ],
    );
  }

  Widget _submitButton() {
    final conflict = _conflictingCode;
    final suggestion = conflict == null ? null : _nextCode(conflict);
    return StockActionButton(
      label: suggestion == null
          ? ProductStrings.confirmImport
          : ProductStrings.suggestedBatchCode(suggestion),
      onPressed: saving
          ? null
          : suggestion == null
          ? _import
          : () {
              _code.text = suggestion;
              setState(() => error = null);
            },
    );
  }

  String _nextCode(String code) {
    final suffix = RegExp(r'-(\d+)$').firstMatch(code);
    final number = int.tryParse(suffix?.group(1) ?? '');
    final end = suffix == null || number == null
        ? '-2'
        : '-${(number + 1).toString().padLeft(suffix.group(1)!.length, '0')}';
    final stem = suffix == null || number == null
        ? code
        : code.substring(0, suffix.start);
    return String.fromCharCodes(stem.runes.take(50 - end.length)) + end;
  }

  Future<void> _chooseProduct() async {
    if (_showProductError) setState(() => _showProductError = false);
    FocusManager.instance.primaryFocus?.unfocus();
    final chosen = await Navigator.of(context).push<Product>(
      MaterialPageRoute(
        builder: (routeContext) => ManagerProductScaffold(
          title: ProductStrings.chooseImportProduct,
          stockStyle: true,
          children: [
            StockProductPicker(
              products: products,
              onPick: (product) => Navigator.of(routeContext).pop(product),
            ),
          ],
        ),
      ),
    );
    if (mounted && chosen != null) setState(() => _product = chosen);
  }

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

  void _cancel() {
    if (!saving) Navigator.of(context).maybePop();
  }

  void _clearExpiryError() {
    if (_expiryError != null) setState(() => _expiryError = null);
  }

  bool _validateImport(DateTime? expiry) {
    final fieldsValid = formKey.currentState?.validate() ?? false;
    setState(() {
      _showProductError = _selected == null;
      _expiryError = _hasExpiry && expiry == null
          ? ProductStrings.expiryRequired
          : _dateError(expiry);
      error = null;
    });
    return fieldsValid && !_showProductError && _expiryError == null;
  }

  Future<void> _import() async {
    if (saving) return;
    final expiry = _hasExpiry ? _expiry : null;
    if (!_validateImport(expiry)) return;
    final preview = _preview;
    if (preview == null) return;
    final code = _code.text.trim();
    if (!await _confirmImport(preview, code) || !mounted) return;
    await submit(
      () => _post(preview, code, expiry),
      (result) {
        if (result != null) _finish(preview, code, expiry, result.stock);
      },
      validate: false,
      fallback: ProductStrings.importingError,
    );
  }

  Future<bool> _confirmImport(_ImportPreview preview, String code) =>
      showBaseConfirm(
        context,
        title: ConfirmStrings.importTitle,
        icon: Icons.move_to_inbox_outlined,
        details: [
          (ConfirmStrings.product, preview.product.name),
          (StockStrings.batchCode, code),
          (ProductStrings.selectImportUnit, preview.unitLabel),
          (ProductStrings.totalImportPrice, preview.totalLabel),
        ],
      );

  String? _dateError(DateTime? expiry) {
    if (!ProductInput.validExpiry(expiry, DateTime.now())) {
      return ProductStrings.expiryPast;
    }
    if (_production case final production?
        when expiry != null && production.isAfter(expiry)) {
      return ProductStrings.dateOrder;
    }
    return null;
  }

  Future<({int? stock})?> _post(
    _ImportPreview preview,
    String code,
    DateTime? expiry,
  ) async {
    try {
      await products.importBatch(
        product: preview.product,
        code: code,
        quantity: preview.quantity,
        price: preview.price,
        production: _production,
        expiry: expiry,
      );
      await products.load();
      if (products.loadError.value != null) return (stock: null);
      final saved = products.products.firstWhereOrNull(
        (product) => product.id == preview.product.id,
      );
      return (stock: saved?.availableBaseQty);
    } on BaseErrorResponse catch (failure) {
      if (failure.statusCode == 409) {
        if (mounted) setState(() => _conflictingCode = code);
        return null;
      }
      rethrow;
    }
  }

  Future<void> _finish(
    _ImportPreview receipt,
    String code,
    DateTime? expiry,
    int? stock,
  ) async {
    final destination = await Navigator.of(context).push<StockDestination>(
      MaterialPageRoute(
        builder: (_) => BatchResultPage(
          title: ProductStrings.importResult,
          heading: '${ProductStrings.importAccepted} $code',
          quantity: '+${receipt.quantity} ${receipt.product.baseUnit}',
          caption: receipt.product.name,
          details: [
            BatchMetric(ProductStrings.selectImportUnit, receipt.unitLabel),
            BatchMetric(ProductStrings.totalImportPrice, receipt.totalLabel),
            BatchMetric(
              ProductStrings.expiryDate,
              expiry == null
                  ? ProductStrings.noDateValue
                  : ProductInput.displayDate(expiry),
            ),
            if (stock != null)
              BatchMetric(
                ProductStrings.availableAfterImport,
                '$stock ${receipt.product.baseUnit}',
                color: BaseColor.tetCrimsonText,
              ),
          ],
        ),
      ),
    );
    if (mounted) {
      Navigator.of(context).pop(destination ?? StockDestination.warehouse);
    }
  }
}

class _ImportPreview {
  const _ImportPreview({
    required this.product,
    required this.unit,
    required this.cartons,
    required this.unitCents,
  });

  final Product product;
  final ProductUnit? unit;
  final int cartons;
  final int unitCents;

  int get rate => unit?.rate ?? 1;
  int get quantity => cartons * rate;
  int get baseCents => (unitCents + rate ~/ 2) ~/ rate;
  num get price => baseCents / 100;
  bool get rounded => baseCents * rate != unitCents;
  String get priceLabel => _money(baseCents);
  String get totalLabel =>
      _money(BigInt.from(baseCents) * BigInt.from(quantity));
  String get unitLabel {
    final selected = '$cartons ${unit?.name ?? product.baseUnit}';
    return rate == 1 ? selected : '$selected × $rate ${product.baseUnit}';
  }

  static String _money(Object cents) {
    final digits = cents.toString().padLeft(3, '0');
    final fixed =
        '${digits.substring(0, digits.length - 2)}.${digits.substring(digits.length - 2)}';
    return '${ProductInput.displayMoney(fixed)} ${ProductStrings.currency}';
  }
}

InputDecoration _fieldDecoration({bool enabled = true}) {
  const border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
    borderSide: BorderSide(color: BaseColor.tetGoldBorder),
  );
  return InputDecoration(
    enabled: enabled,
    filled: true,
    fillColor: BaseColor.white,
    isDense: true,
    constraints: const BoxConstraints(minHeight: BaseButtonSize.secondary),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    border: border,
    enabledBorder: border,
    disabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: BaseColor.tetBurgundy),
    ),
  );
}

class _ImportField extends StatelessWidget {
  const _ImportField({
    required this.label,
    required this.child,
    this.errorText,
  });
  final String label;
  final Widget child;
  final String? errorText;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      Text(
        label,
        style: BaseTextStyles.caption.copyWith(fontWeight: FontWeight.w500),
      ),
      child,
      if (errorText case final message?)
        Text(
          message,
          style: BaseTextStyles.caption.copyWith(color: BaseColor.tetRedIcon),
        ),
    ],
  );
}

class _ImportSummary extends StatelessWidget {
  const _ImportSummary({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: BaseColor.tetCreamSurface,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(spacing: 8, children: children),
  );
}
