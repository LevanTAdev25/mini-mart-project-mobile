import 'package:flutter/cupertino.dart'
    show
        CupertinoActivityIndicator,
        CupertinoSliverRefreshControl,
        RefreshIndicatorMode;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mini_mart_flutter/base/appbar/base_account_menu.dart';
import 'package:mini_mart_flutter/base/responsive/base_adaptive_grid.dart';
import 'package:mini_mart_flutter/base/responsive/base_adaptive_row.dart';
import 'package:mini_mart_flutter/base/responsive/base_content.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/manager_home_strings.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/features/dashboard/view/profile_page.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_bottom_sheet.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/navigation/base_bottom_navigation.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/base/widget/base_empty_state.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';
import 'package:mini_mart_flutter/features/dashboard/controller/dashboard_controller.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_shell.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

import 'package:mini_mart_flutter/features/invoice/binding/invoice_binding.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/invoice/view/invoice_history_page.dart';
import 'package:mini_mart_flutter/features/sales/binding/sales_binding.dart';
import 'package:mini_mart_flutter/features/sales/controller/sales_controller.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_page.dart';
import 'package:mini_mart_flutter/features/product/binding/product_binding.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/view/catalog_page.dart';
import 'package:mini_mart_flutter/features/shift/binding/shift_binding.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_history_controller.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_history_page.dart';

part 'cashier_home_view.dart';
part 'admin_home_view.dart';
part 'cashier_shell.dart';

class DashboardPage extends GetView<DashboardController> {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final access = controller.access;
    if (access == DashboardAccess.manager) {
      return ManagerShell(
        onOpenDestination: (destination) => _open(context, destination),
        onOpenApproval: _openApproval,
      );
    }
    if (access == DashboardAccess.cashier) return const CashierShell();
    return AdminHomeView(onOpen: (destination) => _open(context, destination));
  }

  void _open(BuildContext context, DashboardDestination destination) {
    if (!Get.find<SessionGuard>().allowAction()) return;
    final access = controller.access;
    if (destination == DashboardDestination.overview) return;
    if (destination == DashboardDestination.sales && access.canSell) {
      _openSales();
      return;
    }
    if (destination == DashboardDestination.shifts && access.canManageShifts) {
      showPersonalShift(context);
      return;
    }
    if (destination == DashboardDestination.inventoryImport &&
        access.canManageProducts) {
      _openImport(context);
      return;
    }
    _openRoute(context, destination, access);
  }

  void _openRoute(
    BuildContext context,
    DashboardDestination destination,
    DashboardAccess access,
  ) {
    final route = switch (destination) {
      DashboardDestination.catalog => AppPages.catalog,
      DashboardDestination.invoices => AppPages.invoices,
      DashboardDestination.inventory when access.canSupervise =>
        AppPages.inventory,
      DashboardDestination.reports when access.canSupervise =>
        AppPages.salesReport,
      DashboardDestination.accounts when access.canSupervise =>
        AppPages.employeeAccount,
      _ => null,
    };
    if (route == null) return _unavailable(context);
    Get.toNamed<void>(route);
  }

  void _unavailable(BuildContext context) {
    BaseSnackBar.info(context, StringValue.dashboardUnavailable);
  }

  Future<void> _openApproval() async {
    if (!Get.find<SessionGuard>().allowAction()) return;
    final dashboard = controller;
    await Get.toNamed<void>(AppPages.shiftApproval);
    if (!dashboard.isClosed && dashboard.access == DashboardAccess.manager) {
      await dashboard.loadManagerHome();
    }
  }

  Future<void> _openImport(BuildContext context) async {
    final batchId = await Get.toNamed(AppPages.inventoryImport);
    if (!context.mounted || batchId is! int) return;
    BaseSnackBar.success(context, '${ProductStrings.imported} #$batchId');
  }

  Future<void> _openSales() async {
    final dashboard = controller;
    await Get.toNamed<void>(AppPages.sales);
    if (!dashboard.isClosed) await dashboard.loadShift();
  }
}

class DashboardNavigation extends StatelessWidget {
  const DashboardNavigation({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelected,
  });

  final List<DashboardDestination> tabs;
  final DashboardDestination selected;
  final ValueChanged<DashboardDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BaseColor.surface,
      child: BaseBottomNavigation(
        child: Row(
          children: [
            for (final tab in tabs)
              Expanded(
                child: _DashboardTab(
                  destination: tab,
                  selected: tab == selected,
                  onTap: () => onSelected(tab),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  const _DashboardTab({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final bool selected;

  final DashboardDestination destination;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (label, _, icon) = destination.presentation;
    final color = BaseButtonAppearance.dashboardNav.foreground(selected);
    return BaseButton.decorated(
      selected: selected,
      onPressed: onTap,
      height: BaseBottomNavigation.itemMinimumHeight,
      padding: const EdgeInsets.symmetric(
        horizontal: BaseSpacing.space4,
        vertical: BaseSpacing.space8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: BaseButtonAppearance.dashboardNav.navIndicator(selected),
              borderRadius: BorderRadius.circular(BaseSize.radius12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(BaseSpacing.space8),
              child: Icon(icon, color: color, size: BaseSize.icon17),
            ),
          ),
          const SizedBox(height: BaseSpacing.space2),
          BaseFitText(
            label,
            alignment: Alignment.center,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

extension on DashboardDestination {
  (String, String, IconData) get presentation => switch (this) {
    DashboardDestination.profile => (
      SalesStrings.profile,
      StringValue.empty,
      Icons.person_outline,
    ),
    DashboardDestination.overview => (
      StringValue.dashboardTitle,
      StringValue.empty,
      Icons.home_outlined,
    ),
    DashboardDestination.catalog => (
      StringValue.dashboardCatalog,
      StringValue.dashboardCatalogDescription,
      Icons.inventory_2_outlined,
    ),
    DashboardDestination.sales => (
      StringValue.dashboardSales,
      StringValue.dashboardSalesDescription,
      Icons.shopping_cart_outlined,
    ),
    DashboardDestination.shifts => (
      StringValue.dashboardShifts,
      StringValue.dashboardShiftsDescription,
      Icons.schedule_rounded,
    ),
    DashboardDestination.inventory => (
      StockStrings.title,
      StockStrings.hint,
      Icons.warehouse_outlined,
    ),
    DashboardDestination.inventoryImport => (
      StringValue.dashboardImport,
      StringValue.dashboardImportDescription,
      Icons.move_to_inbox_outlined,
    ),
    DashboardDestination.reports => (
      StringValue.dashboardReports,
      StringValue.dashboardReportsDescription,
      Icons.bar_chart_rounded,
    ),
    DashboardDestination.invoices => (
      InvoiceStrings.title,
      InvoiceStrings.description,
      Icons.receipt_long_outlined,
    ),
    DashboardDestination.accounts => (
      StringValue.dashboardAccounts,
      StringValue.dashboardAccountsDescription,
      Icons.person_add_alt_outlined,
    ),
  };

  Color get cardColor => switch (this) {
    DashboardDestination.invoices ||
    DashboardDestination.catalog => BaseColor.lime,
    DashboardDestination.inventory ||
    DashboardDestination.inventoryImport => BaseColor.peach,
    DashboardDestination.profile ||
    DashboardDestination.shifts ||
    DashboardDestination.accounts => BaseColor.pink,
    DashboardDestination.overview ||
    DashboardDestination.sales ||
    DashboardDestination.reports => BaseColor.lavender,
  };
}
