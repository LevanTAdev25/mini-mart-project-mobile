import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/inventory/controller/inventory_controller.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/inventory/view/manager_batch_pages.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

part 'manager_movement_list.dart';

class SharedInventoryView extends StatelessWidget {
  const SharedInventoryView({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onImport,
    this.onImportProduct,
    this.onOpenProducts,
    this.onAdjust,
    this.onStockDestination,
    this.embedded = false,
  });

  final InventoryController controller;
  final VoidCallback onBack;
  final VoidCallback onImport;
  final ValueChanged<int?>? onImportProduct;
  final VoidCallback? onOpenProducts;
  final bool embedded;
  final void Function(BuildContext, StockRow)? onAdjust;
  final ValueChanged<StockDestination>? onStockDestination;

  @override
  Widget build(BuildContext context) {
    if (embedded) return _buildContent(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: BaseColor.transparent,
        systemNavigationBarColor: BaseColor.transparent,
        systemNavigationBarDividerColor: BaseColor.transparent,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: BaseWidget(
        safeTop: false,
        safeBottom: false,
        backgroundColor: BaseColor.tetCanvas,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              StringIcon.managerBgTet,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            _buildContent(context),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: BaseSize.contentMaxWidth),
          child: Column(
            children: [
              Obx(_buildHeader),
              Obx(_buildPinnedControls),
              Expanded(child: Obx(() => _buildBody(context))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final tab = controller.tab.value;
    final title = switch (tab) {
      StockTab.low => StockStrings.lowStockTitle,
      StockTab.movements => StockStrings.movementsTitle,
      StockTab.batches => StockStrings.warehouseTitle,
    };
    return ManagerCatalogHeader(
      title: title,
      onBack: onBack,
      actionLabel: tab == StockTab.batches
          ? StockStrings.importBatchShort
          : null,
      onAction: onImport,
    );
  }

  Widget _buildPinnedControls() {
    final tab = controller.tab.value;
    if (tab == StockTab.low) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        16,
        ManagerCatalogHeader.tabsTopInset,
        16,
        10,
      ),
      child: Column(
        children: [
          _buildTopTabs(tab),
          if (tab == StockTab.batches) ...[
            const SizedBox(height: 10),
            _buildBatchFilters(),
            if (controller.productId.value != null) ...[
              const SizedBox(height: 10),
              _buildProductFilterChip(),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final tab = controller.tab.value;
    final rows = controller.rows.toList();
    final loading = controller.isShowLoading.value;
    final failure = controller.error.value;
    final more = controller.more.value;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator(
      color: BaseColor.tetBurgundy,
      onRefresh: controller.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          tab == StockTab.low ? ManagerCatalogHeader.tabsTopInset : 4,
          16,
          20 + bottomPad,
        ),
        children: [
          if (tab == StockTab.low && !loading && failure == null) ...[
            _buildLowStockHero(rows.length),
            const SizedBox(height: 14),
          ],
          if (loading && rows.isEmpty)
            _buildSkeletons(tab)
          else if (failure != null && rows.isEmpty)
            _buildErrorCard(failure)
          else if (rows.isEmpty)
            _buildEmptyCard()
          else
            ..._buildRows(context, tab, rows),
          if (loading && rows.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildCardSkeleton(tab),
          ],
          if (more && !loading) ...[
            const SizedBox(height: 12),
            ManagerSecondaryButton(
              label: StockStrings.loadMore,
              onPressed: () => controller.load(next: true),
            ),
          ],
          if (tab == StockTab.batches && !loading) ...[
            const SizedBox(height: 14),
            ManagerSecondaryButton(
              label: StockStrings.viewLowStockButton,
              onPressed: () => controller.load(section: StockTab.low),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTopTabs(StockTab tab) {
    if (isManagerSession) return _underlineTabs(tab);
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: ManagerProductTab(
            label: StockStrings.tabBatches,
            selected: tab == StockTab.batches,
            onPressed: tab == StockTab.batches
                ? null
                : () => controller.load(section: StockTab.batches),
          ),
        ),
        if (onOpenProducts != null)
          Expanded(
            child: ManagerProductTab(
              label: StockStrings.tabProducts,
              selected: false,
              onPressed: onOpenProducts!,
            ),
          ),
        Expanded(
          child: ManagerProductTab(
            label: StockStrings.tabMovements,
            selected: tab == StockTab.movements,
            onPressed: tab == StockTab.movements
                ? null
                : () => controller.load(section: StockTab.movements),
          ),
        ),
      ],
    );
  }

  Widget _underlineTabs(StockTab tab) => ManagerUnderlineTabs<StockTab?>(
    values: [
      StockTab.batches,
      if (onOpenProducts != null) null,
      StockTab.movements,
    ],
    selected: tab,
    labelOf: (value) => switch (value) {
      StockTab.batches => StockStrings.tabBatches,
      StockTab.movements => StockStrings.tabMovements,
      _ => StockStrings.tabProducts,
    },
    onSelected: (value) {
      if (value == null) return onOpenProducts!();
      if (value != tab) controller.load(section: value);
    },
  );

  Widget _buildBatchFilters() => BaseButton.segmented<int>(
    raised: isManagerSession,
    values: const [0, 1, 2],
    selected: controller.filter.value,
    labelOf: (value) =>
        const [StockStrings.all, StockStrings.due, StockStrings.expired][value],
    onSelected: (value) => controller.load(selection: value),
  );

  Widget _buildProductFilterChip() {
    final name = controller.productName.value;
    final label = (name == null || name.isEmpty)
        ? '${StockStrings.sku} #${controller.productId.value}'
        : name;
    return Container(
      padding: const EdgeInsets.only(left: 12, right: 4, top: 2, bottom: 2),
      decoration: BoxDecoration(
        color: BaseColor.tetCreamSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BaseColor.tetGoldBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.filter_alt_outlined,
            size: 16,
            color: BaseColor.tetCrimsonText,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BaseTextStyles.button.copyWith(
                color: BaseColor.tetCrimsonText,
              ),
            ),
          ),
          BaseButton.action(
            role: BaseButtonRole.icon,
            tooltip: StockStrings.clearProductFilter,
            onPressed: controller.clearProductFilter,
            icon: const Icon(Icons.close, size: 18),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(
              width: BaseButtonSize.compact,
              height: BaseButtonSize.compact,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLowStockHero(int count) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Text(
        StockStrings.lowStockCount(count),
        style: BaseTextStyles.screenTitle,
      ),
      Text(
        StockStrings.lowStockBannerHint,
        style: BaseTextStyles.caption.copyWith(color: BaseColor.tetMuted),
      ),
    ],
  );

  List<Widget> _buildRows(
    BuildContext context,
    StockTab tab,
    List<StockRow> rows,
  ) {
    if (tab == StockTab.movements) return movementGroups(rows);
    return [
      for (var i = 0; i < rows.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        switch (tab) {
          StockTab.batches => _batch(context, rows[i]),
          StockTab.low => _LowStockCard(
            row: rows[i],
            onImport: () => _triggerImport(rows[i].productId),
          ),
          StockTab.movements => const SizedBox.shrink(),
        },
      ],
    ];
  }

  Widget _batch(BuildContext context, StockRow row) {
    final card = _BatchCard(
      row: row,
      onTap: () => _openBatchDetail(context, row),
    );
    final adjust = onAdjust;
    if (adjust == null || row.id == null) return card;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        card,
        ManagerSecondaryButton(
          label: StockStrings.adjust,
          onPressed: () => adjust(context, row),
        ),
      ],
    );
  }

  void _triggerImport(int? productId) {
    final handler = onImportProduct;
    if (handler != null) {
      handler(productId);
      return;
    }
    onImport();
  }

  Widget _buildSkeletons(StockTab tab) {
    if (tab == StockTab.movements) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          BaseSkeleton.heading(),
          ManagerProductCard(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: BaseSkeleton.rows(height: 66),
          ),
        ],
      );
    }
    return Column(
      spacing: 12,
      children: [
        if (tab == StockTab.low) _buildLowStockHeroSkeleton(),
        for (var i = 0; i < 3; i++) _buildCardSkeleton(tab),
      ],
    );
  }

  Widget _buildLowStockHeroSkeleton() => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: BaseColor.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: BaseColor.tetGoldBorder),
    ),
    child: BaseSkeleton(
      placeholder: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          BaseSkeleton.block(width: 180, height: 14),
          BaseSkeleton.block(width: 120, height: 28, radius: 8),
          BaseSkeleton.block(width: 220, height: 12),
        ],
      ),
      child: const SizedBox(height: 74, width: double.infinity),
    ),
  );

  Widget _buildCardSkeleton(StockTab tab) {
    final (placeholder, height) = switch (tab) {
      StockTab.low => (_lowCardPlaceholder(), 126.0),
      StockTab.movements => (_movementCardPlaceholder(), 66.0),
      StockTab.batches => (_batchCardPlaceholder(), 72.0),
    };
    return ManagerProductCard(
      child: BaseSkeleton(
        placeholder: placeholder,
        child: SizedBox(height: height, width: double.infinity),
      ),
    );
  }

  Widget _batchCardPlaceholder() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 10,
    children: [
      Row(
        children: [
          Expanded(child: BaseSkeleton.block(height: 16)),
          const SizedBox(width: 16),
          BaseSkeleton.block(width: 72, height: 22, radius: 10),
        ],
      ),
      Row(
        children: [
          BaseSkeleton.block(width: 90, height: 14),
          const Spacer(),
          BaseSkeleton.block(width: 64, height: 16),
        ],
      ),
      BaseSkeleton.block(width: 160, height: 12),
    ],
  );

  Widget _lowCardPlaceholder() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      BaseSkeleton.block(width: 170, height: 16),
      BaseSkeleton.block(width: 120, height: 12),
      BaseSkeleton.block(height: 14),
      BaseSkeleton.block(height: 7, radius: 99),
      BaseSkeleton.block(height: 36, radius: 12),
    ],
  );

  Widget _movementCardPlaceholder() => Row(
    children: [
      BaseSkeleton.block(width: 40, height: 40, radius: 12),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            BaseSkeleton.block(height: 15),
            BaseSkeleton.block(width: 140, height: 12),
          ],
        ),
      ),
      const SizedBox(width: 12),
      BaseSkeleton.block(width: 36, height: 16),
    ],
  );

  Widget _buildErrorCard(String message) {
    return ManagerProductCard(
      child: Column(
        spacing: 12,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: BaseTextStyles.body.copyWith(color: BaseColor.tetRedIcon),
          ),
          ManagerSecondaryButton(
            label: ProductStrings.retry,
            onPressed: controller.load,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard() {
    return ManagerProductCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          StockStrings.empty,
          textAlign: TextAlign.center,
          style: BaseTextStyles.body.copyWith(color: BaseColor.tetMuted),
        ),
      ),
    );
  }

  Future<void> _openBatchDetail(BuildContext context, StockRow row) async {
    if (row.id == null) return;
    final destination = await Navigator.of(context, rootNavigator: true)
        .push<StockDestination>(
          MaterialPageRoute(
            builder: (_) =>
                ManagerBatchDetailPage(controller: controller, row: row),
          ),
        );
    if (context.mounted && destination != null) {
      onStockDestination?.call(destination);
    }
  }
}

class _BatchCard extends StatelessWidget {
  const _BatchCard({required this.row, required this.onTap});

  final StockRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final expiryLine = _expirySubtitle();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: ManagerProductCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            _heading(),
            _balance(),
            Text(expiryLine, style: BaseTextStyles.caption),
          ],
        ),
      ),
    );
  }

  Widget _heading() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Text(
          row.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: BaseTextStyles.itemTitle,
        ),
      ),
      const SizedBox(width: 8),
      _badge(),
    ],
  );
  Widget _badge() {
    final (badgeBg, badgeColor) = _badgeColors(row.status);
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: badgeBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          row.status,
          style: BaseTextStyles.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: badgeColor,
          ),
        ),
      ),
    );
  }

  Widget _balance() => Row(
    children: [
      Expanded(
        child: Text(
          row.caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: BaseTextStyles.itemTitle.copyWith(color: BaseColor.tetMuted),
        ),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          '${row.qty} ${row.unit}'.trim(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: BaseTextStyles.itemTitle.copyWith(
            color: BaseColor.tetCrimsonText,
          ),
        ),
      ),
    ],
  );

  String _expirySubtitle() {
    if (row.expiry == null) return StockStrings.noExpiry;
    final days = row.daysLeft;
    if (days == null) return 'HSD ${row.expiry}';
    return 'HSD ${row.expiry} · ${StockStrings.daysLeftLabel(days)}';
  }

  (Color, Color) _badgeColors(String status) {
    return switch (status) {
      StockStrings.expired => (BaseColor.tetSoftRedBg, BaseColor.tetRedIcon),
      StockStrings.due => (BaseColor.tetCreamSurface, BaseColor.tetAmberIcon),
      StockStrings.available => (
        BaseColor.snackSuccessBg,
        BaseColor.snackSuccessIcon,
      ),
      _ => (BaseColor.tetCreamSurface, BaseColor.tetMuted),
    };
  }
}

class _LowStockCard extends StatelessWidget {
  const _LowStockCard({required this.row, required this.onImport});

  final StockRow row;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final limit = row.threshold ?? 0;
    final ratio = limit <= 0 ? 0.0 : (row.qty / limit).clamp(0.0, 1.0);
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(row.title, style: BaseTextStyles.itemTitle),
          Text(
            ProductStrings.baseUnitSummary(row.caption, row.unit),
            style: BaseTextStyles.caption,
          ),
          _row(
            ProductStrings.availableStock,
            '${row.qty} ${row.unit}'.trim(),
            BaseColor.tetRedIcon,
          ),
          _row(
            StockStrings.limit,
            '$limit ${row.unit}'.trim(),
            BaseColor.tetInk,
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: BaseColor.tetCreamSurface,
              valueColor: AlwaysStoppedAnimation(
                row.qty == 0 ? BaseColor.tetRedIcon : BaseColor.tetAmberIcon,
              ),
            ),
          ),
          const SizedBox(height: 2),
          ManagerPrimaryButton(
            label: StockStrings.importMoreShort,
            compact: true,
            onPressed: onImport,
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, Color valueColor) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BaseTextStyles.body.copyWith(color: BaseColor.tetMuted),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: BaseTextStyles.itemTitle.copyWith(color: valueColor),
        ),
      ],
    );
  }
}
