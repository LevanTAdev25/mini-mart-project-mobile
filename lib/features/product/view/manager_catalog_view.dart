import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/dashboard/view/dashboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_font.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_widgets.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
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
                    _buildHeader(context),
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

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          children: [
            _CatalogButton(
              label: MaterialLocalizations.of(context).backButtonTooltip,
              icon: StringIcon.icArrowLeft,
              iconOnly: true,
              onPressed: () => onNavigate(DashboardDestination.overview),
            ),
            const SizedBox(width: 10),
            const Expanded(
              flex: 3,
              child: Text(ProductStrings.products, style: _CatalogType.title),
            ),
            const SizedBox(width: 8),
            if (controller.canManage)
              Flexible(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _CatalogButton(
                    label: ProductStrings.createNew,
                    icon: StringIcon.icPlus,
                    primary: true,
                    onPressed: onCreate,
                  ),
                ),
              ),
          ],
        ),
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
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            sliver: SliverToBoxAdapter(child: _buildFilters(inactive, loading)),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: _buildResults(products, inactive, loading, failure),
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

  Widget _buildFilters(bool inactive, bool loading) {
    return Column(
      spacing: 14,
      children: [
        if (controller.canManage)
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: _CatalogButton(
                  label: StockStrings.batches,
                  onPressed: () => onOpenStock(StockTab.batches),
                ),
              ),
              const Expanded(
                child: _CatalogButton(
                  label: ProductStrings.products,
                  selected: true,
                ),
              ),
              Expanded(
                child: _CatalogButton(
                  label: ProductStrings.catalogMovements,
                  onPressed: () => onOpenStock(StockTab.movements),
                ),
              ),
            ],
          ),
        _buildSearch(),
        if (controller.canManage) _buildStatusTabs(inactive, loading),
      ],
    );
  }

  Widget _buildStatusTabs(bool inactive, bool loading) {
    return Row(
      spacing: 8,
      children: [
        for (final (value, label) in const [
          (false, ProductStrings.selling),
          (true, ProductStrings.catalogInactive),
        ])
          Expanded(
            child: _CatalogButton(
              label: label,
              selected: value == inactive,
              onPressed: loading ? null : () => controller.selectStatus(value),
            ),
          ),
      ],
    );
  }

  Widget _buildSearch() => TextFormField(
    initialValue: controller.query.value,
    onChanged: (value) => controller.query.value = value,
    style: _CatalogType.body,
    decoration: _CatalogType.searchDecoration.copyWith(
      suffixIcon: IconButton(
        tooltip: ProductStrings.scan,
        onPressed:
            controller.canManage ||
                (!controller.isShowLoading.value &&
                    controller.loadError.value == null)
            ? onScanProduct
            : null,
        icon: const ManagerSvgIcon(
          StringIcon.icScan,
          size: 20,
          color: BaseColor.tetCrimsonText,
        ),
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
        (controller.products.isNotEmpty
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
                  _CatalogButton(
                    label: ProductStrings.retry,
                    onPressed: controller.load,
                  ),
              ],
            ),
    );
  }

  Widget _buildListFooter(bool inactive) {
    if (!inactive) {
      return _CatalogButton(
        label: ProductStrings.viewLowStock,
        outlinedAction: true,
        onPressed: () => onOpenStock(StockTab.low),
      );
    }
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: BaseColor.tetCreamSurface,
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          spacing: 10,
          children: [
            ManagerSvgIcon(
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
          _CatalogButton(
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

class _CatalogButton extends StatelessWidget {
  const _CatalogButton({
    required this.label,
    this.icon,
    this.iconOnly = false,
    this.primary = false,
    this.outlinedAction = false,
    this.selected,
    this.onPressed,
  });

  final String label;
  final String? icon;
  final bool iconOnly;
  final bool primary;
  final bool outlinedAction;
  final bool? selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final filled = primary || selected == true;
    final color = filled
        ? BaseColor.tetWarmWhite
        : outlinedAction
        ? BaseColor.tetCrimsonText
        : _CatalogType.tabInk;
    final radius = BorderRadius.circular(outlinedAction ? 13 : 10);
    return Semantics(
      selected: selected,
      button: true,
      label: iconOnly ? label : null,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: _decoration(filled, radius),
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: outlinedAction ? 44 : 36),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: iconOnly ? 9 : 12,
                  vertical: 7,
                ),
                child: _buildLabel(color, filled),
              ),
            ),
          ),
        ),
      ),
    );
  }

  BoxDecoration _decoration(bool filled, BorderRadius radius) {
    return BoxDecoration(
      borderRadius: radius,
      border: Border.all(
        color: filled ? BaseColor.tetGoldButtonBorder : BaseColor.tetGoldBorder,
      ),
      color: filled ? null : BaseColor.tetWarmWhite,
      gradient: filled
          ? _CatalogType.primaryGradient
          : outlinedAction || iconOnly
          ? _CatalogType.creamGradient
          : null,
      boxShadow: [
        if (filled)
          const BoxShadow(
            color: BaseColor.tetNavShadow,
            blurRadius: 4,
            offset: Offset(0, 3),
          ),
        if (outlinedAction || iconOnly)
          BoxShadow(
            color: BaseColor.tetNavShadow.withValues(alpha: 0.07),
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
      ],
    );
  }

  Widget _buildLabel(Color color, bool filled) {
    final asset = icon;
    if (iconOnly && asset != null) {
      return Center(
        widthFactor: 1,
        heightFactor: 1,
        child: ManagerSvgIcon(asset, size: 22, color: BaseColor.tetInk),
      );
    }
    final style = _CatalogType.action.copyWith(
      color: color,
      fontWeight: filled || outlinedAction ? FontWeight.w600 : FontWeight.w500,
    );
    if (asset == null) {
      return Center(
        heightFactor: 1,
        child: Text(label, style: style, textAlign: TextAlign.center),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        ManagerSvgIcon(asset, size: 18, color: color),
        Flexible(child: Text(label, style: style)),
      ],
    );
  }
}

const _catalogPanel = BoxDecoration(
  color: BaseColor.white,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  border: Border.fromBorderSide(BorderSide(color: BaseColor.tetGoldBorder)),
);

abstract final class _CatalogType {
  static const _font = BaseFont.family;
  static const tabInk = Color(0xFF5A4538);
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
    suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    prefixIconConstraints: const BoxConstraints(minWidth: 42, minHeight: 44),
  );
  static const title = TextStyle(
    fontFamily: _font,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: BaseColor.tetInk,
  );
  static const heading = TextStyle(
    fontFamily: _font,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: BaseColor.tetInk,
  );
  static const body = TextStyle(
    fontFamily: _font,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: BaseColor.tetInk,
  );
  static const secondary = TextStyle(
    fontFamily: _font,
    fontSize: 12,
    height: 17 / 12,
    color: BaseColor.tetMuted,
  );
  static const action = TextStyle(
    fontFamily: _font,
    fontSize: 13,
    height: 18 / 13,
  );
  static const notice = TextStyle(
    fontFamily: _font,
    fontSize: 13,
    height: 18 / 13,
    color: BaseColor.tetCrimsonText,
  );
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      BaseColor.tetButtonStart,
      BaseColor.tetButtonMid,
      BaseColor.tetButtonEnd,
    ],
  );
  static const creamGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [BaseColor.white, BaseColor.tetCanvas],
  );
}
