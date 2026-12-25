import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:mini_mart_flutter/base/widget/base_network_refresh.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_widgets.dart';
import 'package:mini_mart_flutter/features/inventory/view/batch_flow_widgets.dart';
import 'package:mini_mart_flutter/features/product/binding/product_binding.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/inventory/controller/inventory_controller.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';

class ManagerBatchDetailPage extends StatefulWidget {
  const ManagerBatchDetailPage({
    super.key,
    required this.controller,
    required this.row,
    this.onImport,
  });

  final InventoryController controller;
  final StockRow row;
  final ValueChanged<int?>? onImport;

  @override
  State<ManagerBatchDetailPage> createState() => _ManagerBatchDetailPageState();
}

class _ManagerBatchDetailPageState extends State<ManagerBatchDetailPage> {
  StockRow get row => widget.row;
  bool get _isExpired => row.status == StockStrings.expired;

  late Future<StockPage> _movements = _loadMovements();
  Future<StockPage> _loadMovements() => row.id == null
      ? Future.value((rows: <StockRow>[], more: false))
      : widget.controller.batchMovements(row.id!);

  @override
  Widget build(BuildContext context) => BaseNetworkRefresh(
    refresh: () async => setState(() => _movements = _loadMovements()),
    child: _details(context),
  );

  Widget _details(BuildContext context) => ManagerProductScaffold(
    title: _isExpired
        ? StockStrings.expiredBatchTitle
        : StockStrings.batchDetailTitle,
    children: [
      BatchHero(
        caption: _isExpired
            ? '${row.caption} · ${StockStrings.expired}'
            : row.caption,
        quantity: _isExpired
            ? '0 ${row.unit} ${StockStrings.availableQuantity}'
            : StockStrings.batchRatio(row.qty, row.initialQty, row.unit),
        name: row.title,
      ),
      if (!_isExpired) _information(),
      FutureBuilder<StockPage>(future: _movements, builder: _history),
      ..._actions(context),
    ],
  );

  List<Widget> _actions(BuildContext context) => [
    if (!_isExpired)
      ManagerPrimaryButton(
        label: StockStrings.stocktakeAction,
        onPressed: () => _openAdjust(context, 'STOCKTAKE_ADJUST'),
      ),
    if (!_isExpired && row.qty > 0 && row.expiry != null)
      ManagerDangerButton(
        label: StockStrings.damagedAction,
        onPressed: () => _openAdjust(context, 'DAMAGED'),
      ),
    if (!_isExpired && row.expiry == null && widget.onImport != null)
      ManagerSecondaryButton(
        label: ProductStrings.newBatch,
        onPressed: () => widget.onImport!(row.productId),
      ),
    if (_isExpired && row.qty > 0)
      ManagerDangerButton(
        label: StockStrings.expiredWriteoffAction,
        onPressed: () => _openAdjust(context, 'EXPIRED_WRITEOFF'),
      ),
    if (_isExpired)
      ManagerSecondaryButton(
        label: StockStrings.viewMovements,
        onPressed: () => Navigator.of(context).pop(StockDestination.movements),
      ),
  ];

  Widget _information() => ManagerProductCard(
    child: Column(
      spacing: 10,
      children: [
        BatchMetric(
          StockStrings.deadline,
          row.expiry ?? StockStrings.noExpiry,
          color: row.status == StockStrings.due
              ? BaseColor.tetCrimsonText
              : null,
        ),
        if (row.expiry == null && row.manufactured != null)
          BatchMetric(StockStrings.manufactured, row.manufactured!),
        BatchMetric(
          StockStrings.receivedDate,
          row.time ?? ProductStrings.emptyValue,
        ),
        BatchMetric(
          StockStrings.price,
          row.importPrice == null
              ? ProductStrings.emptyValue
              : '${_money(row.importPrice)}/${row.unit}',
        ),
        const Divider(height: 1, color: BaseColor.tetGoldBorder),
        BatchMetric(
          StockStrings.stockValue,
          _multiplyPrice(row.qty),
          emphasize: true,
        ),
      ],
    ),
  );

  Widget _history(BuildContext context, AsyncSnapshot<StockPage> data) {
    if (data.connectionState != ConnectionState.done) {
      return const BatchSkeleton();
    }
    if (data.hasError) {
      return BatchLoadError(
        message: StockStrings.error,
        retry: () => setState(() => _movements = _loadMovements()),
      );
    }
    final rows = data.data?.rows ?? const <StockRow>[];
    if (_isExpired) return _expiredHistory(rows);
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          const Text(
            StockStrings.batchMovements,
            style: BaseTextStyles.sectionTitle,
          ),
          if (rows.isEmpty)
            const Text(StockStrings.empty, style: BaseTextStyles.body),
          for (final (index, movement) in rows.indexed) ...[
            if (index > 0)
              const Divider(height: 1, color: BaseColor.tetGoldBorder),
            _movement(context, movement),
          ],
          if (data.data?.more ?? false)
            ManagerSecondaryButton(
              label: StockStrings.viewMovements,
              onPressed: () =>
                  Navigator.of(context).pop(StockDestination.movements),
            ),
        ],
      ),
    );
  }

  Widget _movement(BuildContext context, StockRow movement) {
    final orderId = movement.orderId;
    final date = [movement.time, movement.actor].nonNulls.join(' · ');
    final label = Row(
      spacing: 8,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(orderId ?? movement.status, style: BaseTextStyles.itemTitle),
              if (date.isNotEmpty)
                Text(
                  date,
                  style: BaseTextStyles.caption.copyWith(
                    color: BaseColor.tetMuted,
                  ),
                ),
            ],
          ),
        ),
        Text(
          _signedQuantity(movement.change ?? 0, row.unit),
          style: BaseTextStyles.button.copyWith(
            color: (movement.change ?? 0) > 0
                ? BaseColor.snackSuccessIcon
                : BaseColor.tetMuted,
          ),
        ),
        if (orderId != null)
          const ManagerSvgIcon(
            StringIcon.icChevronRight,
            size: 16,
            color: BaseColor.tetMuted,
          ),
      ],
    );
    if (orderId == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: label,
      );
    }
    return BaseButton.action(
      role: BaseButtonRole.text,
      padding: EdgeInsets.zero,
      child: label,
      onPressed: () =>
          Get.toNamed<void>(AppPages.invoiceDetail, arguments: orderId),
    );
  }

  Widget _expiredHistory(List<StockRow> rows) {
    final writeoff = rows
        .where((item) => item.kind == 'EXPIRED_WRITEOFF')
        .firstOrNull;
    final quantity = writeoff?.change?.abs();
    return Column(
      spacing: 12,
      children: [
        ManagerProductCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const Text(
                StockStrings.processingHistory,
                style: BaseTextStyles.sectionTitle,
              ),
              BatchMetric(
                StockStrings.deadline,
                row.expiry ?? StockStrings.noExpiry,
              ),
              if (quantity != null)
                BatchMetric(
                  StockStrings.writeoffQuantity,
                  '$quantity ${row.unit}',
                  color: BaseColor.tetRedIcon,
                ),
              BatchMetric(StockStrings.price, _money(row.importPrice)),
              if (quantity != null)
                BatchMetric(
                  StockStrings.writeoffValue,
                  _multiplyPrice(quantity),
                  color: BaseColor.tetRedIcon,
                ),
              if (writeoff?.time case final time?)
                BatchMetric(StockStrings.writeoffTime, time),
            ],
          ),
        ),
        ManagerNoticeBanner(
          message: row.qty == 0 && writeoff != null
              ? StockStrings.writtenOffHint
              : StockStrings.expiredNoAddHint,
          icon: StringIcon.icAlert,
        ),
      ],
    );
  }

  String _multiplyPrice(int quantity) =>
      _money(row.importPrice == null ? null : row.importPrice! * quantity);

  Future<void> _openAdjust(BuildContext context, String initialKind) async {
    final destination = await Navigator.of(context).push<StockDestination>(
      MaterialPageRoute(
        builder: (_) => ManagerBatchAdjustPage(
          controller: widget.controller,
          row: row,
          initialKind: initialKind,
          allowBatchChange: false,
        ),
      ),
    );
    if (destination != null && context.mounted) {
      Navigator.of(context).pop(destination);
    }
  }
}

class BatchHero extends StatelessWidget {
  const BatchHero({
    super.key,
    required this.caption,
    required this.quantity,
    required this.name,
  });
  final String caption;
  final String quantity;
  final String name;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      color: BaseColor.tetBurgundy,
      boxShadow: const [
        BoxShadow(
          color: BaseColor.tetFabShadow,
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(
          caption,
          style: BaseTextStyles.caption.copyWith(
            color: BaseColor.tetGoldFabBorder,
          ),
        ),
        Text(
          quantity,
          style: BaseTextStyles.metric.copyWith(color: BaseColor.tetWarmWhite),
        ),
        Text(
          name,
          style: BaseTextStyles.body.copyWith(color: BaseColor.tetWarmWhite),
        ),
      ],
    ),
  );
}

String _money(num? value) => value == null
    ? ProductStrings.emptyValue
    : '${ProductInput.displayMoney(value.toStringAsFixed(2))} ${ProductStrings.currency}';

String _signedQuantity(int quantity, String unit) =>
    '${quantity > 0
            ? '+'
            : quantity < 0
            ? '−'
            : ''}${quantity.abs()} $unit'
        .trim();

class ManagerBatchAdjustPage extends StatefulWidget {
  const ManagerBatchAdjustPage({
    super.key,
    required this.controller,
    required this.row,
    required this.initialKind,
    this.allowBatchChange = true,
  });

  final InventoryController controller;
  final StockRow row;
  final String initialKind;
  final bool allowBatchChange;

  @override
  State<ManagerBatchAdjustPage> createState() => _ManagerBatchAdjustPageState();
}

class _ManagerBatchAdjustPageState extends State<ManagerBatchAdjustPage> {
  final _formKey = GlobalKey<FormState>();
  final _qtyController = TextEditingController();
  final _noteController = TextEditingController();
  late String _kind = widget.initialKind;
  late StockRow _row = widget.row;
  bool _saving = false;

  bool get _isExpired => _row.status == StockStrings.expired;
  bool get _isStocktake => _kind == 'STOCKTAKE_ADJUST';

  int? get _delta {
    final parsed = int.tryParse(_qtyController.text.trim());
    if (parsed == null) return null;
    if (_isStocktake) return parsed - _row.qty;
    return parsed > 0 ? -parsed : null;
  }

  @override
  void initState() {
    super.initState();
    _qtyController.addListener(_onInputChanged);
  }

  @override
  void dispose() {
    _qtyController
      ..removeListener(_onInputChanged)
      ..dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onInputChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ManagerProductScaffold(
        title: _titleFor(_kind),
        stockStyle: true,
        onBack: _saving ? () {} : null,
        children: [
          if (!_isExpired) _buildModeSwitch(),
          _buildBatchSummary(),
          _buildFormCard(),
          StockActionButton(
            label: _confirmLabelFor(_kind),
            onPressed: _saving ? null : _submit,
          ),
        ],
      ),
    );
  }

  Widget _buildModeSwitch() => BaseButton.segmented<String>(
    values: const ['STOCKTAKE_ADJUST', 'DAMAGED'],
    selected: _kind,
    labelOf: (kind) => kind == 'DAMAGED'
        ? StockStrings.damagedAction
        : StockStrings.types[kind]!,
    onSelected: _saving ? null : _selectKind,
  );

  void _selectKind(String next) {
    if (_kind == next || _saving) return;
    setState(() {
      _kind = next;
      _qtyController.clear();
    });
  }

  Widget _buildBatchSummary() {
    final row = _row;
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Text(row.title, style: BaseTextStyles.sectionTitle),
          _summaryRow(
            StockStrings.batchCode,
            row.caption,
            color: BaseColor.tetCrimsonText,
          ),
          _summaryRow(
            StockStrings.systemStock,
            '${row.qty} ${row.unit}'.trim(),
          ),
          if (widget.allowBatchChange && !_isExpired)
            StockActionButton(
              appearance: BaseButtonAppearance.stockSecondary,
              label: StockStrings.changeBatch,
              onPressed: _saving ? null : _changeBatch,
            ),
        ],
      ),
    );
  }

  Widget _buildFormCard() {
    final delta = _delta;
    final valid = adjustmentError(_row, _kind, delta) == null;
    final after = delta == null ? _row.qty : _row.qty + delta;
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          _quantityField(),
          if (delta != null) ...[
            _summaryRow(
              StockStrings.differenceLabel,
              '${delta > 0 ? '+$delta' : '$delta'} ${_row.unit}'.trim(),
              color: delta >= 0
                  ? BaseColor.snackSuccessIcon
                  : BaseColor.tetRedIcon,
            ),
            if (valid)
              _summaryRow(
                StockStrings.balanceAfter,
                '$after ${_row.unit}'.trim(),
                color: BaseColor.tetCrimsonText,
                emphasize: true,
              ),
          ],
          ManagerProductField(
            label: StockStrings.requiredReason,
            controller: _noteController,
            compactStockField: true,
            hintText: StockStrings.reasonHint,
            validator: _validateNote,
            enabled: !_saving,
          ),
        ],
      ),
    );
  }

  Widget _quantityField() => ManagerProductField(
    label: _isStocktake ? StockStrings.countedQty : StockStrings.damagedQty,
    controller: _qtyController,
    compactStockField: true,
    stockUnit: _row.unit.isEmpty ? null : _row.unit,
    hintText: _isStocktake
        ? StockStrings.countedQtyHint
        : StockStrings.damagedQtyHint,
    validator: _validateQty,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    enabled: !_saving,
  );

  Widget _summaryRow(
    String label,
    String value, {
    Color? color,
    bool emphasize = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: emphasize
                ? BaseTextStyles.itemTitle
                : BaseTextStyles.body.copyWith(color: BaseColor.tetMuted),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style:
                (emphasize
                        ? BaseTextStyles.sectionTitle
                        : BaseTextStyles.itemTitle)
                    .copyWith(color: color),
          ),
        ),
      ],
    );
  }

  String? _validateQty(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed < 0) return StockStrings.bad;
    final delta = _isStocktake ? parsed - _row.qty : -parsed;
    return adjustmentError(_row, _kind, delta);
  }

  String? _validateNote(String? value) {
    if ((value?.trim().length ?? 0) < 3) {
      return StockStrings.reasonRequiredError;
    }
    return null;
  }

  Future<void> _submit() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final delta = _delta;
    if (delta == null) return;
    if (!await _confirmAdjust(delta) || !mounted) return;
    setState(() => _saving = true);
    final result = await widget.controller.adjust(
      _row,
      _kind,
      delta,
      _noteController.text.trim(),
    );
    if (!mounted) return;
    if (result?.adjustment case final adjustment?) {
      await _showResult(adjustment);
      return;
    }
    setState(() => _saving = false);
    if (result != null) BaseSnackBar.error(context, result.message);
  }

  Future<bool> _confirmAdjust(int delta) => showBaseConfirm(
    context,
    title: switch (_kind) {
      'DAMAGED' => ConfirmStrings.damagedTitle,
      'EXPIRED_WRITEOFF' => ConfirmStrings.writeoffTitle,
      _ => ConfirmStrings.stocktakeTitle,
    },
    icon: switch (_kind) {
      'DAMAGED' => Icons.broken_image_outlined,
      'EXPIRED_WRITEOFF' => Icons.delete_forever_outlined,
      _ => Icons.fact_check_outlined,
    },
    danger: !_isStocktake,
    message: ConfirmStrings.irreversible,
    details: [
      (ConfirmStrings.product, _row.title),
      (StockStrings.batchCode, _row.caption),
      (StockStrings.differenceLabel, _signedQuantity(delta, _row.unit)),
      (StockStrings.balanceAfter, '${_row.qty + delta} ${_row.unit}'.trim()),
    ],
  );

  Future<void> _changeBatch() async {
    final batch = await Navigator.of(context).push<StockRow>(
      MaterialPageRoute(
        builder: (_) => ManagerBatchPickerPage(
          controller: widget.controller,
          initialBatch: _row,
          pickOnly: true,
        ),
      ),
    );
    if (!mounted || batch == null || batch.id == _row.id) return;
    setState(() => _row = batch);
    _formKey.currentState?.reset();
    _qtyController.clear();
    _noteController.clear();
  }

  Future<void> _showResult(StockAdjustment adjustment) async {
    final auth = Get.isRegistered<AuthService>()
        ? Get.find<AuthService>()
        : null;
    final user = auth?.getToken()?.user;
    final destination = await Navigator.of(context).push<StockDestination>(
      MaterialPageRoute(
        builder: (_) => BatchResultPage(
          title: StockStrings.adjustmentResult,
          heading: switch (_kind) {
            'DAMAGED' => StockStrings.damageRecorded,
            'EXPIRED_WRITEOFF' => StockStrings.writeoffRecorded,
            _ => StockStrings.stocktakeRecorded,
          },
          quantity: _signedQuantity(
            adjustment.after - adjustment.before,
            _row.unit,
          ),
          caption: _row.caption,
          details: [
            BatchMetric(
              StockStrings.beforeAdjustment,
              '${adjustment.before} ${_row.unit}',
            ),
            BatchMetric(
              StockStrings.balanceAfter,
              '${adjustment.after} ${_row.unit}',
              color: BaseColor.tetCrimsonText,
            ),
            if (user?.fullName ?? user?.username case final name?)
              BatchMetric(StockStrings.actor, name),
          ],
        ),
      ),
    );
    if (mounted) {
      Navigator.of(context).pop(destination ?? StockDestination.warehouse);
    }
  }

  String _titleFor(String kind) => switch (kind) {
    'DAMAGED' => StockStrings.damagedTitle,
    'EXPIRED_WRITEOFF' => StockStrings.expiredWriteoffAction,
    _ => StockStrings.stocktakeTitle,
  };

  String _confirmLabelFor(String kind) => switch (kind) {
    'DAMAGED' => StockStrings.confirmDamaged,
    'EXPIRED_WRITEOFF' => StockStrings.confirmWriteoff,
    _ => StockStrings.confirmStocktake,
  };
}

class ManagerBatchPickerPage extends StatefulWidget {
  const ManagerBatchPickerPage({
    super.key,
    required this.controller,
    this.initialBatch,
    this.pickOnly = false,
  });

  final InventoryController controller;
  final StockRow? initialBatch;
  final bool pickOnly;

  @override
  State<ManagerBatchPickerPage> createState() => _ManagerBatchPickerPageState();
}

class _ManagerBatchPickerPageState extends State<ManagerBatchPickerPage> {
  late final _products = ProductBinding.createController(forImport: true)
    ..onStart();
  bool _openedProducts = false;
  Product? _product;
  late int? _productId = widget.initialBatch?.productId;
  late Future<List<StockRow>>? _batches = _loadBatches();

  Future<List<StockRow>>? _loadBatches() =>
      _productId == null ? null : widget.controller.productBatches(_productId!);

  @override
  void dispose() {
    if (_openedProducts) _products.onDelete();
    super.dispose();
  }

  bool get _canLeave => _productId == null || widget.initialBatch != null;

  @override
  Widget build(BuildContext context) =>
      BaseNetworkRefresh(refresh: _recover, child: _picker());

  Future<void> _recover() async {
    if (_productId == null) return _products.load();
    setState(() => _batches = _loadBatches());
  }

  Widget _picker() => PopScope<Object?>(
    canPop: _canLeave,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _clearProduct();
    },
    child: _buildContent(),
  );

  void _clearProduct() => setState(() {
    _product = null;
    _productId = null;
    _batches = null;
  });

  Widget _buildContent() => ManagerProductScaffold(
    title: StockStrings.selectStocktakeBatch,
    children: [
      if (_productId == null)
        _productPicker()
      else ...[
        StockProductTile(
          title: _product?.name ?? widget.initialBatch?.title ?? '',
          subtitle: _product?.sku ?? '',
          onTap: _chooseProduct,
        ),
        FutureBuilder<List<StockRow>>(future: _batches, builder: _options),
        const ManagerNoticeBanner(message: StockStrings.stocktakeHint),
        ManagerSecondaryButton(
          label: StockStrings.otherProduct,
          onPressed: _chooseProduct,
        ),
      ],
    ],
  );

  Widget _productPicker({ValueChanged<Product>? onPick}) {
    _openedProducts = true;
    return StockProductPicker(
      products: _products,
      onPick: onPick ?? _selectProduct,
    );
  }

  Widget _options(
    BuildContext context,
    AsyncSnapshot<List<StockRow>> snapshot,
  ) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const BatchSkeleton();
    }
    if (snapshot.hasError) {
      return BatchLoadError(
        message: StockStrings.error,
        retry: () => setState(() => _batches = _loadBatches()),
      );
    }
    final batches = snapshot.data ?? const <StockRow>[];
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (batches.isEmpty)
            const Text(StockStrings.noBatches, style: BaseTextStyles.body),
          for (final (index, batch) in batches.indexed) ...[
            if (index > 0)
              const Divider(height: 1, color: BaseColor.tetGoldBorder),
            BatchChoiceRow(
              batch: batch,
              onPick: batch.status == StockStrings.expired
                  ? null
                  : () => _pickBatch(batch),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _chooseProduct() async {
    final product = await Navigator.of(context).push<Product>(
      MaterialPageRoute(
        builder: (routeContext) => ManagerProductScaffold(
          title: StockStrings.selectStocktakeProduct,
          children: [
            _productPicker(
              onPick: (product) => Navigator.of(routeContext).pop(product),
            ),
          ],
        ),
      ),
    );
    if (mounted && product != null) _selectProduct(product);
  }

  void _selectProduct(Product product) => setState(() {
    _product = product;
    _productId = product.id;
    _batches = _loadBatches();
  });

  Future<void> _pickBatch(StockRow batch) async {
    if (widget.pickOnly) {
      Navigator.of(context).pop(batch);
      return;
    }
    final destination = await Navigator.of(context).push<StockDestination>(
      MaterialPageRoute(
        builder: (_) => ManagerBatchAdjustPage(
          controller: widget.controller,
          row: batch,
          initialKind: 'STOCKTAKE_ADJUST',
        ),
      ),
    );
    if (mounted && destination != null) Navigator.of(context).pop(destination);
  }
}

class BatchChoiceRow extends StatelessWidget {
  const BatchChoiceRow({super.key, required this.batch, this.onPick});
  final StockRow batch;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final label = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(batch.caption, style: BaseTextStyles.itemTitle),
                Text(
                  batch.expiry ?? StockStrings.noExpiry,
                  style: BaseTextStyles.caption.copyWith(
                    color: BaseColor.tetMuted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${batch.qty} ${batch.unit}',
            style: BaseTextStyles.button.copyWith(
              color: onPick == null
                  ? BaseColor.tetMuted
                  : BaseColor.tetCrimsonText,
            ),
          ),
          if (onPick != null)
            const ManagerSvgIcon(
              StringIcon.icChevronRight,
              size: 16,
              color: BaseColor.tetMuted,
            ),
        ],
      ),
    );
    if (onPick == null) return label;
    return BaseButton.action(
      role: BaseButtonRole.text,
      padding: EdgeInsets.zero,
      onPressed: onPick,
      child: label,
    );
  }
}
