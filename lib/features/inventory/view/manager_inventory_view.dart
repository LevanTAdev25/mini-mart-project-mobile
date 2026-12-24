import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_widgets.dart';
import 'package:mini_mart_flutter/features/inventory/controller/inventory_controller.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/inventory/view/manager_batch_pages.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class SharedInventoryView extends StatelessWidget {
  const SharedInventoryView({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onImport,
    this.onOpenProducts,
    this.onAdjust,
    this.embedded = false,
  });

  final InventoryController controller;
  final VoidCallback onBack;
  final VoidCallback onImport;
  final VoidCallback? onOpenProducts;
  final bool embedded;
  final void Function(BuildContext, StockRow)? onAdjust;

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
              Obx(() => _buildHeader(context)),
              Expanded(child: Obx(() => _buildBody(context))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final tab = controller.tab.value;
    final title = switch (tab) {
      StockTab.low => StockStrings.lowStockTitle,
      StockTab.movements => StockStrings.movementsTitle,
      StockTab.batches => StockStrings.warehouseTitle,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          _HeaderBackButton(onTap: onBack),
          const SizedBox(width: 12),
          Expanded(
            child: BaseFitText(
              title,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: BaseColor.tetInk,
              ),
            ),
          ),
          if (tab == StockTab.batches) ...[
            const SizedBox(width: 8),
            Flexible(
              flex: 0,
              child: ManagerPrimaryButton(
                label: '+ ${StockStrings.importBatchShort}',
                compact: true,
                onPressed: onImport,
              ),
            ),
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
        padding: EdgeInsets.fromLTRB(16, 4, 16, 20 + bottomPad),
        children: [
          if (tab != StockTab.low) ...[
            _buildTopTabs(tab),
            const SizedBox(height: 10),
          ],
          if (tab == StockTab.batches) ...[
            _buildBatchFilters(),
            const SizedBox(height: 14),
          ],
          if (tab == StockTab.low && !loading && failure == null) ...[
            _buildLowStockHero(rows.length),
            const SizedBox(height: 14),
          ],
          if (loading && rows.isEmpty)
            _buildSkeletons()
          else if (failure != null && rows.isEmpty)
            _buildErrorCard(failure)
          else if (rows.isEmpty)
            _buildEmptyCard()
          else
            ..._buildRows(context, tab, rows),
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
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: _FilterPill(
            label: StockStrings.tabBatches,
            selected: tab == StockTab.batches,
            onTap: () => controller.load(section: StockTab.batches),
          ),
        ),
        if (onOpenProducts != null)
          Expanded(
            child: _FilterPill(
              label: StockStrings.tabProducts,
              selected: false,
              onTap: onOpenProducts!,
            ),
          ),
        Expanded(
          child: _FilterPill(
            label: StockStrings.tabMovements,
            selected: tab == StockTab.movements,
            onTap: () => controller.load(section: StockTab.movements),
          ),
        ),
      ],
    );
  }

  Widget _buildBatchFilters() {
    final selected = controller.filter.value;
    const items = [
      (0, StockStrings.all),
      (1, StockStrings.due),
      (2, StockStrings.expired),
    ];
    return Row(
      spacing: 8,
      children: [
        for (final item in items)
          Expanded(
            child: _FilterPill(
              label: item.$2,
              selected: selected == item.$1,
              onTap: () => controller.load(selection: item.$1),
            ),
          ),
      ],
    );
  }

  Widget _buildLowStockHero(int count) {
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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          const Text(
            StockStrings.lowStockBannerTitle,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: BaseColor.tetGoldFabBorder,
            ),
          ),
          Text(
            StockStrings.lowStockCount(count),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: BaseColor.tetWarmWhite,
            ),
          ),
          const Text(
            StockStrings.lowStockBannerHint,
            style: TextStyle(fontSize: 12.5, color: BaseColor.tetWarmWhite),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildRows(
    BuildContext context,
    StockTab tab,
    List<StockRow> rows,
  ) {
    return [
      for (var i = 0; i < rows.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        switch (tab) {
          StockTab.batches => _batch(context, rows[i]),
          StockTab.low => _LowStockCard(row: rows[i], onImport: onImport),
          StockTab.movements => _MovementCard(row: rows[i]),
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

  Widget _buildSkeletons() {
    return Column(
      spacing: 12,
      children: [
        for (var i = 0; i < 3; i++)
          BaseSkeleton(
            placeholder: BaseSkeleton.block(height: 108, radius: 18),
            child: const SizedBox(height: 108, width: double.infinity),
          ),
      ],
    );
  }

  Widget _buildErrorCard(String message) {
    return ManagerProductCard(
      child: Column(
        spacing: 12,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: BaseColor.tetRedIcon, fontSize: 14),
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
    return const ManagerProductCard(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Text(
          StockStrings.empty,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: BaseColor.tetMuted),
        ),
      ),
    );
  }

  Future<void> _openBatchDetail(BuildContext context, StockRow row) async {
    if (row.id == null) return;
    await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            ManagerBatchDetailPage(controller: controller, row: row),
      ),
    );
  }
}

class _HeaderBackButton extends StatelessWidget {
  const _HeaderBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: MaterialLocalizations.of(context).backButtonTooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: BaseColor.tetCreamSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: BaseColor.tetGoldTileBorder),
          ),
          alignment: Alignment.center,
          child: const ManagerSvgIcon(
            StringIcon.icArrowLeft,
            size: 18,
            color: BaseColor.tetInk,
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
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
          child: BaseFitText(
            label,
            alignment: Alignment.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: selected ? BaseColor.tetWarmWhite : BaseColor.tetInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _BatchCard extends StatelessWidget {
  const _BatchCard({required this.row, required this.onTap});

  final StockRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeColor) = _badgeColors(row.status);
    final expiryLine = _expirySubtitle();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: ManagerProductCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    row.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: BaseColor.tetInk,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      row.status,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    row.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: BaseColor.tetMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: Text(
                    '${row.qty} ${row.unit}'.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: BaseColor.tetCrimsonText,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              expiryLine,
              style: const TextStyle(fontSize: 13, color: BaseColor.tetMuted),
            ),
          ],
        ),
      ),
    );
  }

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
          Text(
            row.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: BaseColor.tetInk,
            ),
          ),
          Text(
            ProductStrings.baseUnitSummary(row.caption, row.unit),
            style: const TextStyle(fontSize: 13, color: BaseColor.tetMuted),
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
            style: const TextStyle(fontSize: 13.5, color: BaseColor.tetMuted),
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
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _MovementCard extends StatelessWidget {
  const _MovementCard({required this.row});

  final StockRow row;

  @override
  Widget build(BuildContext context) {
    final delta = row.change ?? 0;
    final positive = delta > 0;
    final (icon, bg, fg) = _iconStyle(row.kind);
    final deltaText = positive ? '+$delta' : '$delta';
    return ManagerProductCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 3,
              children: [
                Text(
                  '${row.status} · ${row.title}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: BaseColor.tetInk,
                  ),
                ),
                Text(
                  [if (row.time != null) row.time!, row.caption].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: BaseColor.tetMuted,
                  ),
                ),
                if (row.note != null)
                  Text(
                    row.note!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: BaseColor.tetMuted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            deltaText,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: positive
                  ? BaseColor.snackSuccessIcon
                  : BaseColor.tetRedIcon,
            ),
          ),
        ],
      ),
    );
  }

  (IconData, Color, Color) _iconStyle(String? kind) {
    return switch (kind) {
      'IMPORT' || 'RETURN' => (
        Icons.local_shipping_outlined,
        BaseColor.snackSuccessBg,
        BaseColor.snackSuccessIcon,
      ),
      'DAMAGED' || 'EXPIRED_WRITEOFF' => (
        Icons.warning_amber_rounded,
        BaseColor.tetSoftRedBg,
        BaseColor.tetRedIcon,
      ),
      'STOCKTAKE_ADJUST' => (
        Icons.tune_rounded,
        BaseColor.tetCreamSurface,
        BaseColor.tetAmberIcon,
      ),
      _ => (
        Icons.shopping_bag_outlined,
        BaseColor.tetCreamSurface,
        BaseColor.tetInk,
      ),
    };
  }
}
