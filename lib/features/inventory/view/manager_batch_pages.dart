import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/inventory/controller/inventory_controller.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';

class ManagerBatchDetailPage extends StatelessWidget {
  const ManagerBatchDetailPage({
    super.key,
    required this.controller,
    required this.row,
  });

  final InventoryController controller;
  final StockRow row;

  bool get _isExpired => row.status == StockStrings.expired;

  @override
  Widget build(BuildContext context) {
    return ManagerProductScaffold(
      title: StockStrings.batchDetailTitle,
      children: [
        _buildHeroCard(),
        _buildInfoCard(),
        if (_isExpired)
          const ManagerNoticeBanner(message: StockStrings.expiredNoAddHint),
        if (!_isExpired)
          ManagerPrimaryButton(
            label: StockStrings.stocktakeAction,
            onPressed: () => _openAdjust(context, 'STOCKTAKE_ADJUST'),
          ),
        if (row.qty > 0)
          ManagerDangerButton(
            label: _isExpired
                ? StockStrings.expiredWriteoffAction
                : StockStrings.damagedAction,
            onPressed: () => _openAdjust(
              context,
              _isExpired ? 'EXPIRED_WRITEOFF' : 'DAMAGED',
            ),
          ),
      ],
    );
  }

  Widget _buildHeroCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            BaseColor.tetButtonStart,
            BaseColor.tetButtonMid,
            BaseColor.tetButtonEnd,
          ],
        ),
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
            row.caption,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: BaseColor.tetGoldFabBorder,
            ),
          ),
          Text(
            StockStrings.batchRatio(row.qty, row.initialQty, row.unit),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: BaseColor.tetWarmWhite,
            ),
          ),
          Text(
            row.title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: BaseColor.tetWarmWhite,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    final unitPrice = row.importPrice;
    final priceText = unitPrice == null
        ? ProductStrings.emptyValue
        : '${ProductInput.displayMoney(unitPrice.toString())} ${ProductStrings.currency}/${row.unit}';
    final totalValue = unitPrice == null
        ? ProductStrings.emptyValue
        : '${ProductInput.displayMoney((unitPrice * row.qty).toStringAsFixed(0))} ${ProductStrings.currency}';
    return ManagerProductCard(
      child: Column(
        spacing: 12,
        children: [
          _infoRow(
            StockStrings.deadline,
            row.expiry ?? StockStrings.noExpiry,
            valueColor: _isExpired
                ? BaseColor.tetRedIcon
                : BaseColor.tetCrimsonText,
          ),
          _infoRow(
            StockStrings.manufactured,
            row.manufactured ?? ProductStrings.emptyValue,
          ),
          _infoRow(StockStrings.price, priceText),
          const Divider(height: 1, color: BaseColor.tetGoldBorder),
          _infoRow(StockStrings.stockValue, totalValue, emphasize: true),
        ],
      ),
    );
  }

  Widget _infoRow(
    String label,
    String value, {
    Color? valueColor,
    bool emphasize = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
              color: emphasize ? BaseColor.tetInk : BaseColor.tetMuted,
            ),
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
              fontSize: emphasize ? 16 : 14.5,
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w700,
              color: valueColor ?? BaseColor.tetInk,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openAdjust(BuildContext context, String initialKind) async {
    final adjusted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ManagerBatchAdjustPage(
          controller: controller,
          row: row,
          initialKind: initialKind,
        ),
      ),
    );
    if (adjusted == true && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }
}

class ManagerBatchAdjustPage extends StatefulWidget {
  const ManagerBatchAdjustPage({
    super.key,
    required this.controller,
    required this.row,
    required this.initialKind,
  });

  final InventoryController controller;
  final StockRow row;
  final String initialKind;

  @override
  State<ManagerBatchAdjustPage> createState() => _ManagerBatchAdjustPageState();
}

class _ManagerBatchAdjustPageState extends State<ManagerBatchAdjustPage> {
  final _formKey = GlobalKey<FormState>();
  final _qtyController = TextEditingController();
  final _noteController = TextEditingController();
  late String _kind = widget.initialKind;
  bool _saving = false;

  bool get _isExpired => widget.row.status == StockStrings.expired;
  bool get _isStocktake => _kind == 'STOCKTAKE_ADJUST';

  int? get _delta {
    final parsed = int.tryParse(_qtyController.text.trim());
    if (parsed == null) return null;
    if (_isStocktake) return parsed - widget.row.qty;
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
        children: [
          if (!_isExpired) _buildModeSwitch(),
          _buildBatchSummary(),
          _buildFormCard(),
          ManagerPrimaryButton(
            label: _confirmLabelFor(_kind),
            onPressed: _saving ? null : _submit,
          ),
          ManagerSecondaryButton(
            label: ProductStrings.cancel,
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSwitch() {
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: _ModePill(
            label: StockStrings.types['STOCKTAKE_ADJUST']!,
            selected: _kind == 'STOCKTAKE_ADJUST',
            onTap: () => _selectKind('STOCKTAKE_ADJUST'),
          ),
        ),
        Expanded(
          child: _ModePill(
            label: StockStrings.damagedAction,
            selected: _kind == 'DAMAGED',
            onTap: () => _selectKind('DAMAGED'),
          ),
        ),
      ],
    );
  }

  void _selectKind(String next) {
    if (_kind == next || _saving) return;
    setState(() {
      _kind = next;
      _qtyController.clear();
    });
  }

  Widget _buildBatchSummary() {
    final row = widget.row;
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Text(
            row.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: BaseColor.tetInk,
            ),
          ),
          _summaryRow(
            StockStrings.batchCode,
            row.caption,
            color: BaseColor.tetCrimsonText,
          ),
          _summaryRow(StockStrings.systemStock, '${row.qty} ${row.unit}'.trim()),
        ],
      ),
    );
  }

  Widget _buildFormCard() {
    final delta = _delta;
    final valid = validAdjustment(widget.row.qty, _kind, delta);
    final after = delta == null ? widget.row.qty : widget.row.qty + delta;
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          ManagerProductField(
            label: _isStocktake
                ? StockStrings.countedQty
                : StockStrings.damagedQty,
            controller: _qtyController,
            hintText: _isStocktake
                ? StockStrings.countedQtyHint
                : StockStrings.damagedQtyHint,
            validator: _validateQty,
            keyboardType: TextInputType.number,
          ),
          if (delta != null) ...[
            _summaryRow(
              StockStrings.differenceLabel,
              '${delta > 0 ? '+$delta' : '$delta'} ${widget.row.unit}'.trim(),
              color: delta >= 0
                  ? BaseColor.snackSuccessIcon
                  : BaseColor.tetRedIcon,
            ),
            if (valid)
              _summaryRow(
                StockStrings.balanceAfter,
                '$after ${widget.row.unit}'.trim(),
                color: BaseColor.tetCrimsonText,
                emphasize: true,
              ),
          ],
          ManagerProductField(
            label: StockStrings.requiredReason,
            controller: _noteController,
            hintText: StockStrings.reasonHint,
            validator: _validateNote,
          ),
        ],
      ),
    );
  }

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
            style: TextStyle(
              fontSize: 14,
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
              color: emphasize ? BaseColor.tetInk : BaseColor.tetMuted,
            ),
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
              fontSize: emphasize ? 15.5 : 14,
              fontWeight: FontWeight.w700,
              color: color ?? BaseColor.tetInk,
            ),
          ),
        ),
      ],
    );
  }

  String? _validateQty(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed < 0) return StockStrings.bad;
    final delta = _isStocktake ? parsed - widget.row.qty : -parsed;
    if (!validAdjustment(widget.row.qty, _kind, delta)) return StockStrings.bad;
    return null;
  }

  String? _validateNote(String? value) {
    if ((value?.trim().length ?? 0) < 3) return StockStrings.reasonRequiredError;
    return null;
  }

  Future<void> _submit() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final delta = _delta;
    if (delta == null) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final result = await widget.controller.adjust(
      widget.row,
      _kind,
      delta,
      _noteController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (result == null) return;
    if (result.ok) {
      BaseSnackBar.success(context, result.message);
      Navigator.of(context).pop(true);
      return;
    }
    BaseSnackBar.error(context, result.message);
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

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BaseColor.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected ? null : BaseColor.tetCreamSurface,
            gradient: selected
                ? const LinearGradient(
                    colors: [
                      BaseColor.tetButtonStart,
                      BaseColor.tetButtonMid,
                      BaseColor.tetButtonEnd,
                    ],
                  )
                : null,
            border: Border.all(
              color: selected
                  ? BaseColor.tetGoldButtonBorder
                  : BaseColor.tetGoldTileBorder,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: selected ? BaseColor.tetWarmWhite : BaseColor.tetInk,
            ),
          ),
        ),
      ),
    );
  }
}
