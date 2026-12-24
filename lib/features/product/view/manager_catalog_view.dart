import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/dashboard/view/dashboard.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_widgets.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

String _catalogPrice(Product product) {
  final unit =
      product.units.firstWhereOrNull((unit) => unit.rate == 1) ??
      product.units.firstOrNull;
  if (unit == null) return ProductStrings.emptyValue;
  return '${ProductInput.displayMoney(unit.price)} ${ProductStrings.currency}';
}

class SharedCatalogView extends StatelessWidget {
  const SharedCatalogView({
    super.key,
    required this.controller,
    required this.onCreate,
    required this.onScanProduct,
    required this.onOpenProduct,
    required this.onRestore,
    required this.onNavigate,
    required this.onOpenStock,
    this.embedded = false,
  });

  final ProductController controller;
  final VoidCallback onCreate;
  final VoidCallback onScanProduct;
  final ValueChanged<Product> onOpenProduct;
  final ValueChanged<Product> onRestore;
  final ValueChanged<DashboardDestination> onNavigate;
  final ValueChanged<StockTab> onOpenStock;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    if (embedded && controller.canManage) return _buildPage(context);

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
            _buildPage(context),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: BaseSize.contentMaxWidth,
                ),
                child: Column(
                  children: [
                    ManagerCatalogHeader(
                      title: ProductStrings.products,
                      onBack: () => onNavigate(DashboardDestination.overview),
                      actionLabel: controller.canManage
                          ? ProductStrings.createNew
                          : null,
                      onAction: onCreate,
                    ),
                    Expanded(child: Obx(_buildCatalog)),
                  ],
                ),
              ),
            ),
          ),
          if (!embedded && controller.access == DashboardAccess.admin)
            DashboardNavigation(
              tabs: controller.access.tabs,
              selected: DashboardDestination.catalog,
              onSelected: onNavigate,
            ),
          if (!embedded && controller.access == DashboardAccess.manager)
            ManagerBottomNav(
              selected: DashboardDestination.inventory,
              onSelect: onNavigate,
              onScan: () => onNavigate(DashboardDestination.sales),
            ),
        ],
      ),
    );
  }

  Widget _buildCatalog() {
    final inactive = controller.canManage && controller.inactive.value;
    final loading = controller.isShowLoading.value;
    final failure = controller.loadError.value;
    final products = controller.visibleProducts;
    return RefreshIndicator(
      color: BaseColor.tetBurgundy,
      onRefresh: controller.load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              16,
              ManagerCatalogHeader.tabsTopInset,
              16,
              16,
            ),
            sliver: SliverToBoxAdapter(child: _buildFilters(inactive, loading)),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: _buildResults(products, inactive, loading, failure),
          ),
          if (!loading && failure == null && controller.more.value)
            SliverToBoxAdapter(
              child: BaseButton.action(
                role: BaseButtonRole.text,
                onPressed: controller.loadingMore.value
                    ? null
                    : controller.loadMore,
                child: const Text(ProductStrings.loadMore),
              ),
            ),
          if (controller.canManage)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              sliver: SliverToBoxAdapter(child: _buildListFooter(inactive)),
            ),
        ],
      ),
    );
  }

  bool get _modern => controller.access == DashboardAccess.manager;

  Widget _buildFilters(bool inactive, bool loading) {
    final status = controller.canManage
        ? _buildStatusTabs(inactive, loading)
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (controller.canManage) _modern ? _underlineTabs() : _pillTabs(),
        if (_modern) ?status,
        _buildSearch(),
        if (!_modern) ?status,
      ],
    );
  }

  Widget _underlineTabs() => ManagerUnderlineTabs<StockTab?>(
    values: const [StockTab.batches, null, StockTab.movements],
    selected: null,
    labelOf: (tab) => switch (tab) {
      StockTab.batches => StockStrings.tabBatches,
      StockTab.movements => StockStrings.tabMovements,
      _ => StockStrings.tabProducts,
    },
    onSelected: (tab) {
      if (tab != null) onOpenStock(tab);
    },
  );

  Widget _pillTabs() => Row(
    spacing: 8,
    children: [
      Expanded(
        child: ManagerProductTab(
          label: StockStrings.tabBatches,
          onPressed: () => onOpenStock(StockTab.batches),
        ),
      ),
      const Expanded(
        child: ManagerProductTab(
          label: StockStrings.tabProducts,
          selected: true,
        ),
      ),
      Expanded(
        child: ManagerProductTab(
          label: StockStrings.tabMovements,
          onPressed: () => onOpenStock(StockTab.movements),
        ),
      ),
    ],
  );

  Widget _buildStatusTabs(bool inactive, bool loading) =>
      BaseButton.segmented<bool>(
        raised: _modern,
        values: const [false, true],
        selected: inactive,
        labelOf: (value) =>
            value ? ProductStrings.catalogInactive : ProductStrings.selling,
        onSelected: loading ? null : controller.selectStatus,
      );

  Widget _buildSearch() => TextFormField(
    initialValue: controller.query.value,
    onChanged: controller.search,
    style: _CatalogType.body,
    decoration: _CatalogType.searchDecoration.copyWith(
      suffixIcon: BaseButton.action(
        role: BaseButtonRole.managerScanIcon,
        tooltip: ProductStrings.scan,
        onPressed:
            controller.canManage ||
                (!controller.isShowLoading.value &&
                    controller.loadError.value == null)
            ? onScanProduct
            : null,
        icon: const ManagerSvgIcon(StringIcon.icScan, size: 20),
      ),
    ),
  );

  Widget _buildResults(
    List<Product> products,
    bool inactive,
    bool loading,
    String? failure,
  ) {
    if (loading || failure != null || products.isEmpty) {
      return SliverToBoxAdapter(
        child: _buildListState(inactive, loading, failure),
      );
    }
    if (inactive) {
      return SliverList.separated(
        itemCount: products.length,
        itemBuilder: (_, index) => _InactiveProductCard(
          product: products[index],
          onRestore: () => onRestore(products[index]),
        ),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
      );
    }
    return DecoratedSliver(
      decoration: _catalogPanel,
      sliver: SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverList.separated(
          itemCount: products.length,
          itemBuilder: (_, index) => _SellingProductRow(
            product: products[index],
            showPrice: !controller.canManage,
            onTap: () => onOpenProduct(products[index]),
          ),
          separatorBuilder: (_, _) => const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1, color: BaseColor.tetGoldBorder),
          ),
        ),
      ),
    );
  }

  Widget _buildListState(bool inactive, bool loading, String? failure) {
    final message =
        failure ??
        (controller.query.value.trim().isNotEmpty ||
                controller.products.isNotEmpty
            ? ProductStrings.noResults
            : inactive
            ? ProductStrings.emptyInactive
            : ProductStrings.empty);
    return Container(
      decoration: _catalogPanel,
      padding: const EdgeInsets.all(16),
      child: loading
          ? const _CatalogSkeleton()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Text(
                  message,
                  style: _CatalogType.body,
                  textAlign: TextAlign.center,
                ),
                if (failure != null)
                  ManagerCatalogButton(
                    label: ProductStrings.retry,
                    onPressed: controller.load,
                  ),
              ],
            ),
    );
  }

  Widget _buildListFooter(bool inactive) {
    if (!inactive) {
      return ManagerCatalogButton(
        label: ProductStrings.viewLowStock,
        outlinedAction: true,
        onPressed: () => onOpenStock(StockTab.low),
      );
    }
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: BaseColor.tetCreamSurface,
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          spacing: 10,
          children: [
            const ManagerSvgIcon(
              StringIcon.icShieldCheck,
              size: 24,
              color: BaseColor.tetCrimsonText,
            ),
            Expanded(
              child: Text(
                ProductStrings.inactiveHistoryPreserved,
                style: _CatalogType.notice,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SellingProductRow extends StatelessWidget {
  const _SellingProductRow({
    required this.product,
    required this.onTap,
    required this.showPrice,
  });

  final bool showPrice;

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final quantity = product.availableBaseQty;
    final low = !showPrice && product.hasLowStock;
    final color = low ? BaseColor.tetRedIcon : BaseColor.tetBurgundy;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              spacing: 10,
              children: [
                _buildIcon(color, low),
                Expanded(child: _buildDetails(quantity, color)),
                const ManagerSvgIcon(
                  StringIcon.icChevronRight,
                  size: 16,
                  color: BaseColor.tetMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIcon(Color color, bool low) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: low ? BaseColor.tetSoftRedBg : BaseColor.tetCreamSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ManagerSvgIcon(StringIcon.icPackage, size: 20, color: color),
    );
  }

  Widget _buildDetails(int? quantity, Color color) {
    final identity = _buildIdentity();
    if (!showPrice && quantity == null) return identity;

    final stock = Text(
      showPrice ? _catalogPrice(product) : '$quantity ${product.baseUnit}',
      style: _CatalogType.body.copyWith(color: color),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = MediaQuery.textScalerOf(context).scale(160);
        if (constraints.maxWidth < width) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [identity, stock],
          );
        }
        return Row(
          spacing: 8,
          children: [
            Expanded(child: identity),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth / 3),
              child: stock,
            ),
          ],
        );
      },
    );
  }

  Widget _buildIdentity() {
    final subtitle = !showPrice && product.hasLowStock
        ? ProductStrings.catalogLowStock
        : ProductStrings.catalogUnitCount(product.units.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 3,
      children: [
        Text(product.name, style: _CatalogType.body),
        Text('${product.sku} · $subtitle', style: _CatalogType.secondary),
      ],
    );
  }
}

class _InactiveProductCard extends StatelessWidget {
  const _InactiveProductCard({required this.product, required this.onRestore});

  final Product product;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final quantity = product.availableBaseQty;
    return Container(
      decoration: _catalogPanel,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(product.name, style: _CatalogType.heading),
          ..._inactiveDetails(product),
          if (quantity != null) _buildStock(quantity),
          ManagerCatalogButton(
            label: ProductStrings.restore,
            outlinedAction: true,
            onPressed: onRestore,
          ),
        ],
      ),
    );
  }

  List<Widget> _inactiveDetails(Product product) {
    final unit = product.units.firstWhereOrNull((u) => u.rate == 1);
    final barcode = ProductInput.optionalText(
      unit?.barcode ?? StringValue.empty,
    );
    final price = unit == null
        ? ProductStrings.emptyValue
        : '${ProductInput.displayMoney(unit.price)} ${ProductStrings.currency}';
    return [
      BaseDetailRow(label: ProductStrings.productCode, value: product.sku),
      BaseDetailRow(label: ProductStrings.baseUnit, value: product.baseUnit),
      BaseDetailRow(
        label: ProductStrings.sellingUnits,
        value: product.units.length.toString(),
      ),
      BaseDetailRow(
        label: ProductStrings.sellingPrice,
        value: price,
        valueColor: BaseColor.tetCrimsonText,
      ),
      BaseDetailRow(
        label: ProductStrings.barcodeLabel,
        value: barcode ?? ProductStrings.emptyValue,
      ),
    ];
  }

  Widget _buildStock(int quantity) => Row(
    spacing: 8,
    children: [
      const Expanded(
        child: Text(
          ProductStrings.availableStock,
          style: _CatalogType.secondary,
        ),
      ),
      Expanded(
        child: Text(
          '$quantity ${product.baseUnit}',
          style: _CatalogType.body,
          textAlign: TextAlign.end,
        ),
      ),
    ],
  );
}

class _CatalogSkeleton extends StatelessWidget {
  const _CatalogSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: ProductStrings.catalogLoading,
      child: BaseSkeleton(
        placeholder: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final fraction in [0.78, 0.58, 0.69]) _buildRow(fraction),
          ],
        ),
        child: const SizedBox(height: 202, width: double.infinity),
      ),
    );
  }

  Widget _buildRow(double fraction) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        spacing: 10,
        children: [
          BaseSkeleton.block(width: 40, height: 40, radius: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                FractionallySizedBox(
                  widthFactor: fraction,
                  child: BaseSkeleton.block(height: 13),
                ),
                BaseSkeleton.block(width: 66, height: 10),
              ],
            ),
          ),
          BaseSkeleton.block(width: 32, height: 12),
        ],
      ),
    );
  }
}

const _catalogPanel = BoxDecoration(
  color: BaseColor.white,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  border: Border.fromBorderSide(BorderSide(color: BaseColor.tetGoldBorder)),
);

abstract final class _CatalogType {
  static const _searchBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
    borderSide: BorderSide(color: BaseColor.tetGoldBorder),
  );
  static final searchDecoration = InputDecoration(
    hintText: ProductStrings.managerSearchHint,
    hintStyle: body.copyWith(color: BaseColor.tetCrimsonText),
    fillColor: BaseColor.white,
    filled: true,
    isDense: true,
    border: _searchBorder,
    enabledBorder: _searchBorder,
    focusedBorder: _searchBorder.copyWith(
      borderSide: const BorderSide(color: BaseColor.tetBurgundy),
    ),
    prefixIcon: const Center(
      widthFactor: 1,
      child: ManagerSvgIcon(
        StringIcon.icSearch,
        size: 20,
        color: BaseColor.tetMuted,
      ),
    ),
    suffixIconConstraints: const BoxConstraints(
      minWidth: BaseButtonSize.icon,
      minHeight: BaseButtonSize.icon,
    ),
    prefixIconConstraints: const BoxConstraints(minWidth: 42, minHeight: 44),
  );
  static const heading = BaseTextStyles.sectionTitle;
  static const body = BaseTextStyles.body;
  static const secondary = BaseTextStyles.caption;
  static final notice = BaseTextStyles.caption.copyWith(
    color: BaseColor.tetCrimsonText,
  );
}
