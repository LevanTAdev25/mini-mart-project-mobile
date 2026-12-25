import 'package:mini_mart_flutter/base/form/base_dropdown.dart';
import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/inventory/view/manager_inventory_view.dart';
import 'package:mini_mart_flutter/features/inventory/view/batch_flow_widgets.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import '../controller/inventory_controller.dart';
import '../model/stock.dart';

class InventoryPage extends BaseGetWidget<InventoryController> {
  const InventoryPage({
    super.key,
    this.tabController,
    this.onBack,
    this.onOpenProducts,
    this.onImport,
    this.onImportProduct,
    this.onStockDestination,
  });

  final InventoryController? tabController;
  final VoidCallback? onBack;
  final VoidCallback? onOpenProducts;
  final VoidCallback? onImport;
  final ValueChanged<int?>? onImportProduct;
  final ValueChanged<StockDestination>? onStockDestination;

  @override
  InventoryController get controller => tabController ?? super.controller;

  @override
  RefreshCallback? get networkRefresh => controller.load;

  @override
  Widget buildWidgets() {
    final admin =
        Get.isRegistered<AuthService>() &&
        Get.find<AuthService>().getToken()?.user?.role == 'ADMIN';
    return SharedInventoryView(
      controller: controller,
      embedded: tabController != null,
      onBack: onBack ?? () => Get.back<void>(),
      onOpenProducts: onOpenProducts,
      onImport: onImport ?? _openImport,
      onImportProduct: onImportProduct ?? _openImport,
      onAdjust: admin ? _adjust : null,
      onStockDestination: onStockDestination ?? _showDestination,
    );
  }

  Future<void> _openImport([int? productId]) async {
    final batchId = await Get.toNamed<Object?>(
      AppPages.inventoryImport,
      arguments: productId,
    );
    if (controller.isClosed) return;
    if (batchId is StockDestination) {
      _showDestination(batchId);
    } else if (batchId is int) {
      await controller.load(section: StockTab.batches);
    }
  }

  void _showDestination(StockDestination destination) {
    switch (destination) {
      case StockDestination.overview:
        openStandaloneStockDestination(destination);
      case StockDestination.warehouse:
        controller.load(section: StockTab.batches);
      case StockDestination.movements:
        controller.load(section: StockTab.movements);
    }
  }

  Future<void> _adjust(BuildContext context, StockRow row) async {
    final messenger = ScaffoldMessenger.of(context);
    final input = await showModalBottomSheet<(String, int, String)>(
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: BaseColor.tetCanvas,
      context: context,
      builder: (_) => _AdjustDialog(row),
    );
    if (input == null || !context.mounted) return;
    final result = await controller.adjust(row, input.$1, input.$2, input.$3);
    if (result != null && messenger.mounted) {
      BaseSnackBar.showWith(
        messenger,
        result.message,
        type: result.ok ? BaseSnackBarType.success : BaseSnackBarType.error,
      );
    }
  }
}

class _AdjustDialog extends StatefulWidget {
  const _AdjustDialog(this.row);
  final StockRow row;
  @override
  State<_AdjustDialog> createState() => _AdjustState();
}

class _AdjustState extends State<_AdjustDialog> {
  String kind = adjustments.first, note = '';
  int? delta;
  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final valid = adjustmentError(row, kind, delta) == null;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: BaseSpacing.employeeAccountBody.add(
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: BaseSpacing.space16,
          children: [
            const ProductSection(title: StockStrings.adjust),
            BaseIdentity(
              title: row.title,
              subtitle:
                  '${StockStrings.batchCode} ${row.caption} · ${StockStrings.balance(row.qty, row.unit)}',
              icon: Icons.inventory_2_outlined,
            ),
            _kind(),
            ..._fields(valid),
            if (valid)
              ProductPanel(
                color: BaseColor.posMint,
                child: ProductSection(
                  title: StockStrings.balanceAfter,
                  trailing: '${row.qty} → ${row.qty + delta!}',
                ),
              ),
            ..._actions(valid && note.trim().length >= 3).reversed,
          ],
        ),
      ),
    );
  }

  Widget _kind() => BaseDropdown<String>(
    value: kind,
    label: StockStrings.reason,
    options: {for (final type in adjustments) type: StockStrings.types[type]!},
    onChanged: (v) => setState(() => kind = v),
  );
  List<Widget> _fields(bool valid) => [
    TextField(
      keyboardType: const TextInputType.numberWithOptions(signed: true),
      decoration: InputDecoration(
        labelText: StockStrings.delta,
        errorText: delta == null
            ? null
            : adjustmentError(widget.row, kind, delta),
        errorMaxLines: 3,
      ),
      onChanged: (v) => setState(() => delta = int.tryParse(v.trim())),
    ),
    TextField(
      decoration: const InputDecoration(
        labelText: StockStrings.requiredReason,
        helperText: StockStrings.reasonRequiredError,
      ),
      onChanged: (v) => setState(() => note = v),
    ),
  ];
  Future<void> _confirm() async {
    final row = widget.row;
    final change = delta!;
    final accepted = await showBaseConfirm(
      context,
      title: ConfirmStrings.stocktakeTitle,
      icon: Icons.fact_check_outlined,
      message: ConfirmStrings.irreversible,
      details: [
        (ConfirmStrings.product, row.title),
        (StockStrings.batchCode, row.caption),
        (StockStrings.reason, StockStrings.types[kind]!),
        (StockStrings.balanceAfter, '${row.qty} → ${row.qty + change}'),
      ],
    );
    if (accepted && mounted) Navigator.pop(context, (kind, change, note));
  }

  List<Widget> _actions(bool valid) => [
    BaseButton.action(
      role: BaseButtonRole.text,
      onPressed: () => Navigator.pop(context),
      child: const Text(InvoiceStrings.cancel),
    ),
    BaseButton.action(
      role: BaseButtonRole.filled,
      onPressed: valid ? _confirm : null,
      child: const Text(StockStrings.adjust),
    ),
  ];
}
