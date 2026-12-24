import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/view/create_product_page.dart';
import 'package:mini_mart_flutter/features/product/view/manager_catalog_view.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_bottom_sheet.dart';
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
    builder: (context) => buildLoadingOverlay(
      () => SharedCatalogView(
        controller: controller,
        embedded: tabController != null,
        onCreate: () => _create(context),
        onScanProduct: () => _scan(context),
        onOpenProduct: (product) => _detail(context, product),
        onRestore: (product) => _restore(context, product),
        onNavigate: (destination) => _navigate(context, destination),
        onOpenStock: _openStock,
      ),
    ),
  );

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
    if (!controller.canManage || !controller.hasSession) return;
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
    final result =
        await Navigator.of(
          context,
          rootNavigator: controller.access != DashboardAccess.cashier,
        ).push<bool>(
          MaterialPageRoute(
            builder: (_) =>
                ProductDetailPage(products: controller, product: product),
          ),
        );
    if (!context.mounted) return;
    if (result != true) return;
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
      Product? match;
      try {
        match = await products.inactiveBarcode(code);
      } catch (_) {
        if (context.mounted) {
          BaseSnackBar.error(context, ProductStrings.loadError);
        }
        return;
      }
      if (!context.mounted) return;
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
        showPersonalShift(context);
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
    if (!controller.canManage) return;
    if (onTabStock case final openStock?) {
      openStock(section);
      return;
    }
    Get.toNamed<void>(AppPages.inventory, arguments: section);
  }
}
