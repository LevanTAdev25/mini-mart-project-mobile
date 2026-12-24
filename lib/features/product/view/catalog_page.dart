import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/dashboard/view/dashboard.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/view/create_product_page.dart';
import 'package:mini_mart_flutter/features/product/view/manager_catalog_view.dart';
import 'package:mini_mart_flutter/features/product/view/product_detail_page.dart';
import 'package:mini_mart_flutter/features/product/view/product_scanner_page.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';

class CatalogPage extends BaseGetWidget<ProductController> {
  const CatalogPage({
    super.key,
    this.tabController,
    this.onTabBack,
    this.onTabStock,
  });

  final ProductController? tabController;
  final VoidCallback? onTabBack;
  final ValueChanged<StockTab>? onTabStock;

  @override
  ProductController get controller => tabController ?? super.controller;

  @override
  Widget buildWidgets() => Builder(
    builder: (context) {
      if (controller.access == DashboardAccess.manager) {
        return _managerCatalog(context);
      }
      return _defaultCatalog(context);
    },
  );

  Widget _managerCatalog(BuildContext context) => buildLoadingOverlay(
    () => ManagerCatalogView(
      controller: controller,
      embedded: tabController != null,
      onCreate: () => _create(context),
      onScanProduct: () => _scan(context),
      onOpenProduct: (product) => _detail(context, product),
      onRestore: (product) => _restore(context, product),
      onNavigate: (destination) => _navigate(context, destination),
      onOpenStock: _openStock,
    ),
  );

  Widget _defaultCatalog(BuildContext context) => ProductLayout(
    title: StringValue.dashboardCatalog,
    footer: DashboardNavigation(
      tabs: controller.access.tabs,
      selected: DashboardDestination.catalog,
      onSelected: (destination) => _navigate(context, destination),
    ),
    body: buildLoadingOverlay(() => _content(context)),
  );

  Widget _content(BuildContext context) {
    final loading = controller.isShowLoading.value;
    final failure = controller.loadError.value;
    final matches = controller.visibleProducts;
    return ListView(
      padding: BaseSpacing.employeeAccountBody,
      children: [
        ProductHeading(
          eyebrow: controller.canManage
              ? ProductStrings.detailEyebrow
              : ProductStrings.catalogEyebrow,
          title: ProductStrings.catalogTitle,
          subtitle: ProductStrings.catalogHint,
        ),
        const SizedBox(height: BaseSpacing.space12),
        if (controller.canManage) ...[
          _statusTabs(loading),
          const SizedBox(height: BaseSpacing.space12),
        ],
        _search(context, enabled: !loading && failure == null),
        const SizedBox(height: BaseSpacing.space12),
        if (loading)
          Center(child: BaseWidget.buildLoading())
        else if (failure != null)
          _loadFailure(failure)
        else
          ..._results(context, matches),
      ],
    );
  }

  Widget _statusTabs(bool loading) => SegmentedButton<bool>(
    showSelectedIcon: false,
    segments: const [
      ButtonSegment(value: false, label: Text(ProductStrings.selling)),
      ButtonSegment(value: true, label: Text(ProductStrings.inactive)),
    ],
    selected: {controller.inactive.value},
    onSelectionChanged: loading
        ? null
        : (values) => controller.selectStatus(values.single),
  );

  Widget _search(BuildContext context, {required bool enabled}) => TextField(
    onChanged: (value) => controller.query.value = value,
    decoration: InputDecoration(
      hintText: ProductStrings.searchHint,
      prefixIcon: const Icon(Icons.search),
      suffixIcon: IconButton(
        tooltip: ProductStrings.scan,
        onPressed: enabled ? () => _scan(context) : null,
        icon: const Icon(Icons.qr_code_scanner, color: BaseColor.primary),
      ),
    ),
  );

  String get _emptyMessage {
    if (controller.products.isNotEmpty) return ProductStrings.noResults;
    return controller.inactive.value
        ? ProductStrings.emptyInactive
        : ProductStrings.empty;
  }

  List<Widget> _results(BuildContext context, List<Product> matches) => [
    ProductSection(
      title: ProductStrings.products,
      trailing: '${matches.length} ${ProductStrings.productCount}',
    ),
    const SizedBox(height: BaseSpacing.space8),
    if (matches.isEmpty)
      controller.inactive.value
          ? BaseNotice(_emptyMessage, icon: Icons.inventory_2_outlined)
          : ProductPanel(child: Text(_emptyMessage)),
    for (final product in matches)
      controller.inactive.value
          ? _inactiveTile(context, product)
          : _productTile(product, () => _detail(context, product)),
    if (controller.canManage && !controller.inactive.value) ...[
      const SizedBox(height: BaseSpacing.space8),
      FilledButton.tonalIcon(
        style: FilledButton.styleFrom(
          backgroundColor: BaseColor.lavender,
          foregroundColor: BaseColor.primary,
        ),
        onPressed: () => _create(context),
        icon: const Icon(Icons.add),
        label: const Text(ProductStrings.add),
      ),
    ],
    Align(
      alignment: Alignment.centerRight,
      child: IconButton(
        tooltip: StringValue.dashboardRetry,
        icon: const Icon(Icons.refresh),
        onPressed: controller.load,
      ),
    ),
  ];

  Widget _inactiveTile(BuildContext context, Product product) => Padding(
    padding: const EdgeInsets.only(bottom: BaseSpacing.space12),
    child: ProductPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BaseSpacing.space10,
        children: [
          BaseIdentity(
            title: product.name,
            subtitle: StringValue.empty,
            tint: BaseColor.pink,
            icon: Icons.inventory_2_outlined,
          ),
          const Align(
            alignment: Alignment.centerLeft,
            child: BaseBadge(
              ProductStrings.inactive,
              color: BaseColor.pink,
              icon: Icons.pause_circle_outline,
            ),
          ),
          const Divider(height: 1, color: BaseColor.outline),
          ..._inactiveDetails(product),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              backgroundColor: BaseColor.lavender,
              foregroundColor: BaseColor.primary,
            ),
            onPressed: () => _restore(context, product),
            icon: const Icon(Icons.restore_rounded),
            label: const Text(ProductStrings.restore),
          ),
        ],
      ),
    ),
  );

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
        valueColor: BaseColor.primary,
      ),
      BaseDetailRow(
        label: ProductStrings.barcodeLabel,
        value: barcode ?? ProductStrings.emptyValue,
      ),
    ];
  }

  Widget _loadFailure(String failure) => ProductPanel(
    child: Column(
      children: [
        Text(failure),
        TextButton(
          onPressed: controller.load,
          child: const Text(ProductStrings.retry),
        ),
      ],
    ),
  );

  Widget _productTile(Product product, VoidCallback onTap) {
    final unit =
        product.units.firstWhereOrNull((unit) => unit.rate == 1) ??
        product.units.firstOrNull;
    final price = unit == null
        ? ProductStrings.emptyValue
        : '${ProductInput.displayMoney(unit.price)} ${ProductStrings.currency}';
    return Card(
      color: BaseColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BaseSpacing.space14),
        side: const BorderSide(color: BaseColor.outline),
      ),
      margin: const EdgeInsets.only(bottom: BaseSpacing.space8),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: BaseColor.lavender,
          foregroundColor: BaseColor.primary,
          child: Icon(Icons.inventory_2_outlined),
        ),
        title: Text(
          product.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${product.sku} · ${product.units.length} ${ProductStrings.unitCount}',
        ),
        trailing: Text(
          price,
          style: const TextStyle(
            color: BaseColor.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        onTap: onTap,
      ),
    );
  }

  Future<void> _restore(BuildContext context, Product product) async {
    final products = controller;
    if (!products.canManage || !products.hasSession) return;
    if (!await confirmRestore(context, product) || !context.mounted) return;
    products.isLoadingOverlay.value = true;
    try {
      await products.restore(product);
      if (context.mounted) {
        BaseSnackBar.success(context, ProductStrings.restored);
      }
    } catch (error) {
      if (!context.mounted) return;
      BaseSnackBar.error(
        context,
        ProductController.messageFor(error, ProductStrings.restoreError),
      );
    } finally {
      if (!products.isClosed) products.isLoadingOverlay.value = false;
    }
  }

  Future<void> _create(BuildContext context) async {
    if (!controller.hasSession) return;
    final restored = await Navigator.of(context, rootNavigator: true)
        .push<bool>(
          MaterialPageRoute(
            builder: (_) => CreateProductPage(products: controller),
          ),
        );
    if (!context.mounted || restored == null) return;
    BaseSnackBar.success(
      context,
      restored ? ProductStrings.restored : ProductStrings.saved,
    );
  }

  Future<void> _detail(BuildContext context, Product product) async {
    if (!controller.hasSession) return;
    final deactivated = await Navigator.of(context, rootNavigator: true)
        .push<bool>(
          MaterialPageRoute(
            builder: (_) =>
                ProductDetailPage(products: controller, product: product),
          ),
        );
    if (!context.mounted || deactivated != true) return;
    BaseSnackBar.success(context, ProductStrings.deactivated);
  }

  Future<void> _scan(BuildContext context) async {
    final products = controller;
    if (!products.hasSession) return;
    if (!ProductScannerPage.supported) {
      BaseSnackBar.error(context, ProductStrings.scanError);
      return;
    }
    FocusScope.of(context).unfocus();
    final code = await Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(builder: (_) => const ProductScannerPage()),
    );
    if (!context.mounted || code == null || !products.hasSession) return;
    if (products.inactive.value) {
      final match = products.inactiveBarcode(code);
      if (match == null) {
        BaseSnackBar.error(context, ProductStrings.inactiveLookupError);
        return;
      }
      await _restore(context, match);
      return;
    }
    await _lookup(context, products, code);
  }

  Future<void> _lookup(
    BuildContext context,
    ProductController products,
    String code,
  ) async {
    products.isLoadingOverlay.value = true;
    Product? match;
    try {
      match = await products.lookup(code);
    } catch (error) {
      if (context.mounted) {
        final message = error is BaseErrorResponse && error.statusCode == 404
            ? ProductStrings.lookupError
            : ProductController.messageFor(error, ProductStrings.loadError);
        BaseSnackBar.error(context, message);
      }
    } finally {
      if (!products.isClosed) products.isLoadingOverlay.value = false;
    }
    if (context.mounted && match != null) await _detail(context, match);
  }

  void _navigate(BuildContext context, DashboardDestination destination) {
    if (!controller.hasSession || controller.isLoadingOverlay.value) return;
    switch (destination) {
      case DashboardDestination.catalog:
        return;
      case DashboardDestination.overview:
        if (onTabBack case final back?) {
          back();
        } else {
          Navigator.of(context).maybePop();
        }
      case DashboardDestination.shifts:
        Get.toNamed<void>(AppPages.shifts);
      case DashboardDestination.reports:
        Get.toNamed<void>(AppPages.salesReport);
      case DashboardDestination.sales:
        Get.toNamed<void>(AppPages.sales);
      case DashboardDestination.inventory:
        _openStock(StockTab.batches);
      default:
        showProductMessage(context, StringValue.dashboardUnavailable);
    }
  }

  void _openStock(StockTab section) {
    if (!controller.hasSession || controller.isLoadingOverlay.value) return;
    if (onTabStock case final openStock?) {
      openStock(section);
      return;
    }
    Get.toNamed<void>(AppPages.inventory, arguments: section);
  }
}
