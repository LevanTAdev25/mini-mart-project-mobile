import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/inventory/view/manager_inventory_view.dart';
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
  });

  final InventoryController? tabController;
  final VoidCallback? onBack;
  final VoidCallback? onOpenProducts;
  final VoidCallback? onImport;

  @override
  InventoryController get controller => tabController ?? super.controller;

  bool get _isManager {
    if (tabController != null) return true;
    if (!Get.isRegistered<AuthService>()) return false;
    return Get.find<AuthService>().getToken()?.user?.role == 'MANAGER';
  }

  @override
  Widget buildWidgets() {
    if (_isManager) {
      return ManagerInventoryView(
        controller: controller,
        embedded: tabController != null,
        onBack: onBack ?? () => Get.back<void>(),
        onOpenProducts: onOpenProducts,
        onImport: onImport ?? _openImport,
      );
    }
    return ProductLayout(
      title: StockStrings.title,
      onBack: onBack,
      body: buildLoadingOverlay(_list),
    );
  }

  Future<void> _openImport() async {
    final batchId = await Get.toNamed<Object?>(AppPages.inventoryImport);
    if (batchId is int && !controller.isClosed) {
      await controller.load(section: StockTab.batches);
    }
  }

  Widget _header() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: BaseSpacing.space12,
    children: [
      const ProductHeading(
        eyebrow: StockStrings.eyebrow,
        title: StockStrings.heading,
        subtitle: StockStrings.intro,
      ),
      BaseSegments<StockTab>(
        selected: controller.tab.value,
        labels: {for (final t in StockTab.values) t: t.label},
        onChanged: controller.isShowLoading.value
            ? null
            : (t) => controller.load(section: t),
      ),
      if (controller.tab.value == StockTab.batches) _filters(),
    ],
  );

  Widget _filters() {
    const labels = [StockStrings.all, StockStrings.soon, StockStrings.expired];
    return Wrap(
      spacing: BaseSpacing.space4,
      children: [
        for (final e in labels.indexed)
          ChoiceChip(
            showCheckmark: false,
            selectedColor: BaseColor.lime,
            label: Text(e.$2),
            selected: controller.filter.value == e.$1,
            onSelected: controller.isShowLoading.value
                ? null
                : (_) => controller.load(selection: e.$1),
          ),
      ],
    );
  }

  Widget _list() {
    final rows = controller.rows.toList();
    final header = _header();
    final loading = controller.isShowLoading.value;
    final end = _end(
      controller.error.value,
      controller.more.value,
      rows.isEmpty,
    );
    return RefreshIndicator(
      onRefresh: controller.load,
      child: ListView.separated(
        key: ValueKey(controller.tab.value),
        padding: BaseSpacing.employeeAccountBody,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: rows.length + 2,
        separatorBuilder: (_, _) => const SizedBox(height: BaseSpacing.space12),
        itemBuilder: (context, i) {
          if (i == 0) return header;
          if (i <= rows.length) return _row(context, rows[i - 1]);
          return loading ? Center(child: BaseWidget.buildLoading()) : end;
        },
      ),
    );
  }

  Widget _row(BuildContext context, StockRow row) {
    final (icon, tint) = _style(row);
    final badge = BaseBadge(row.status, color: tint);
    return ProductPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: BaseSpacing.space12,
        children: [
          BaseIdentity(
            title: row.title,
            subtitle: StringValue.empty,
            icon: icon,
            tint: tint,
            trailing: row.id == null ? null : _adjustButton(context, row),
          ),
          if (row.kind != null) badge,
          const Divider(height: 1, color: BaseColor.outline),
          BaseDetailRow(
            label: controller.tab.value == StockTab.low
                ? StockStrings.sku
                : StockStrings.batchCode,
            value: row.caption,
          ),
          for (final field in row.fields) _field(context, field),
          if (row.id != null)
            BaseDetailRow(
              label: StockStrings.deadline,
              value: row.expiry ?? ProductStrings.emptyValue,
            ),
          if (row.kind == null) badge,
        ],
      ),
    );
  }

  Widget _adjustButton(BuildContext context, StockRow row) =>
      IconButton.filledTonal(
        tooltip: StockStrings.adjust,
        icon: const Icon(Icons.tune),
        onPressed: () => _adjust(context, row),
      );

  Widget _field(BuildContext context, StockField field) => BaseDetailRow(
    label: field.label,
    value: field.value,
    valueColor: switch (field.change) {
      > 0 => Colors.green.shade800,
      < 0 => Theme.of(context).colorScheme.error,
      _ => null,
    },
  );

  (IconData, Color) _style(StockRow row) {
    if (row.id != null) {
      final color = switch (row.status) {
        StockStrings.expired => BaseColor.pink,
        StockStrings.due => BaseColor.peach,
        StockStrings.noExpiry => BaseColor.lavender,
        _ => BaseColor.lime,
      };
      return (Icons.inventory_2_outlined, color);
    }
    return switch (row.kind) {
      'IMPORT' || 'RETURN' => (Icons.south_west_rounded, BaseColor.lime),
      'SALE' => (Icons.north_east_rounded, BaseColor.lavender),
      'STOCKTAKE_ADJUST' => (Icons.balance, BaseColor.peach),
      null when row.qty > 0 => (Icons.low_priority_rounded, BaseColor.peach),
      _ => (Icons.warning_amber_rounded, BaseColor.pink),
    };
  }

  Widget _end(String? failure, bool more, bool empty) {
    if (failure != null) {
      return BaseNotice(failure, retry: () => controller.load(next: !empty));
    }
    if (more) {
      return TextButton(
        onPressed: () => controller.load(next: true),
        child: const Text(InvoiceStrings.more),
      );
    }
    return empty
        ? const BaseNotice(StockStrings.empty)
        : const SizedBox.shrink();
  }

  Future<void> _adjust(BuildContext context, StockRow row) async {
    final messenger = ScaffoldMessenger.of(context);
    final input = await showModalBottomSheet<(String, int, String)>(
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: BaseColor.canvas,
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
    final valid = validAdjustment(row.qty, kind, delta);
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
                color: BaseColor.lime,
                child: ProductSection(
                  title: StockStrings.balanceAfter,
                  trailing: '${row.qty} → ${row.qty + delta!}',
                ),
              ),
            ..._actions(valid).reversed,
          ],
        ),
      ),
    );
  }

  Widget _kind() => DropdownButtonFormField<String>(
    initialValue: kind,
    decoration: const InputDecoration(labelText: StockStrings.reason),
    isExpanded: true,
    items: [
      for (final type in adjustments)
        DropdownMenuItem(value: type, child: Text(StockStrings.types[type]!)),
    ],
    onChanged: (v) => setState(() => kind = v!),
  );
  List<Widget> _fields(bool valid) => [
    TextField(
      keyboardType: const TextInputType.numberWithOptions(signed: true),
      decoration: InputDecoration(
        labelText: StockStrings.delta,
        errorText: delta != null && !valid ? StockStrings.bad : null,
        errorMaxLines: 3,
      ),
      onChanged: (v) => setState(() => delta = int.tryParse(v.trim())),
    ),
    TextField(
      decoration: const InputDecoration(labelText: StockStrings.note),
      onChanged: (v) => note = v,
    ),
  ];
  List<Widget> _actions(bool valid) => [
    TextButton(
      onPressed: () => Navigator.pop(context),
      child: const Text(InvoiceStrings.cancel),
    ),
    FilledButton(
      onPressed: valid
          ? () => Navigator.pop(context, (kind, delta!, note))
          : null,
      child: const Text(StockStrings.adjust),
    ),
  ];
}
