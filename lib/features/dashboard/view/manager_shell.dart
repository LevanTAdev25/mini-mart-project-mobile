import 'package:mini_mart_flutter/base/widget/base_network_refresh.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/features/invoice/binding/invoice_binding.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/features/invoice/view/manager_invoice_history.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_hub_view.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_view.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_widgets.dart';
import 'package:mini_mart_flutter/features/inventory/controller/inventory_controller.dart';
import 'package:mini_mart_flutter/features/inventory/inventory_binding.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/inventory/view/inventory_page.dart';
import 'package:mini_mart_flutter/features/inventory/view/manager_batch_pages.dart';
import 'package:mini_mart_flutter/features/product/binding/product_binding.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/view/catalog_page.dart';
import 'package:mini_mart_flutter/features/sales_report/binding/sales_report_binding.dart';
import 'package:mini_mart_flutter/features/sales_report/controller/sales_report_controller.dart';
import 'package:mini_mart_flutter/features/sales_report/view/sales_report_page.dart';
import 'package:mini_mart_flutter/features/shift/binding/shift_binding.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_controller.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_page.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class ManagerShell extends StatefulWidget {
  const ManagerShell({
    super.key,
    required this.onOpenDestination,
    required this.onOpenApproval,
  });

  final ValueChanged<DashboardDestination> onOpenDestination;
  final VoidCallback onOpenApproval;

  @override
  State<ManagerShell> createState() => _ManagerShellState();
}

class _ManagerShellState extends State<ManagerShell> {
  static const _tabs = [
    DashboardDestination.overview,
    DashboardDestination.inventory,
    DashboardDestination.shifts,
    DashboardDestination.reports,
  ];

  final _stockKey = GlobalKey<NavigatorState>();
  final _shiftKey = GlobalKey<NavigatorState>();
  final _reportKey = GlobalKey<NavigatorState>();
  final _showingProducts = ValueNotifier(false);
  final _visited = {DashboardDestination.overview};
  DashboardDestination _selected = DashboardDestination.overview;
  bool _returnToProducts = false;

  InventoryController? _inventory;
  ProductController? _products;
  ShiftController? _shift;
  ShiftController? _approvals;
  SalesReportController? _report;
  InvoiceController? _invoices;

  @override
  void dispose() {
    _showingProducts.dispose();
    // The shell owns these instances independently of standalone routes.
    _inventory?.onDelete();
    _products?.onDelete();
    _shift?.onDelete();
    _approvals?.onDelete();
    _report?.onDelete();
    _invoices?.onDelete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: _selected == DashboardDestination.overview,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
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
          resizeToAvoidBottomInset: false,
          backgroundColor: BaseColor.tetCanvas,
          body: _buildLayout(context),
        ),
      ),
    );
  }

  Widget _buildLayout(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboardOpen = media.viewInsets.bottom > 0;
    final navClearance = keyboardOpen ? 0.0 : media.padding.bottom + 94;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          StringIcon.managerBgTet,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
        Positioned.fill(
          child: MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(bottom: navClearance),
            ),
            child: IndexedStack(
              index: _tabs.indexOf(_selected),
              children: [for (final tab in _tabs) _buildTab(tab)],
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ManagerBottomNav(
            selected: _selected,
            onSelect: _selectTab,
            onScan: () => _openDestination(DashboardDestination.sales),
          ),
        ),
      ],
    );
  }

  Widget _buildTab(DashboardDestination tab) {
    if (!_visited.contains(tab)) return const SizedBox.shrink();
    final page = switch (tab) {
      DashboardDestination.overview => ManagerHomeView(
        onOpenDestination: _openDestination,
        onOpenApproval: widget.onOpenApproval,
        onOpenStocktake: _openStocktake,
      ),
      DashboardDestination.inventory => _navigator(_stockKey, _buildStock),
      DashboardDestination.shifts => _navigator(_shiftKey, _buildShiftHub),
      DashboardDestination.reports => _navigator(_reportKey, _buildReport),
      _ => const SizedBox.shrink(),
    };
    return TickerMode(
      enabled: _selected == tab,
      child: ExcludeFocus(excluding: _selected != tab, child: page),
    );
  }

  Widget _navigator(GlobalKey<NavigatorState> key, WidgetBuilder builder) {
    return HeroControllerScope.none(
      child: Navigator(
        key: key,
        onGenerateRoute: (settings) =>
            MaterialPageRoute<void>(settings: settings, builder: builder),
      ),
    );
  }

  Widget _buildStock(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _showingProducts,
      builder: (context, showingProducts, _) => IndexedStack(
        index: showingProducts ? 1 : 0,
        children: [
          if (_inventory case final inventory?)
            TickerMode(
              enabled: !showingProducts,
              child: InventoryPage(
                tabController: inventory,
                onBack: _back,
                onOpenProducts: _openCatalog,
                onImport: () => _openImport(context),
                onImportProduct: (id) => _openImport(context, productId: id),
                onStockDestination: _showStockDestination,
              ),
            )
          else
            const SizedBox.shrink(),
          if (_products case final products?)
            TickerMode(
              enabled: showingProducts,
              child: CatalogPage(
                tabController: products,
                onTabBack: _back,
                onTabStock: (tab) => _openInventory(tab, fromProducts: true),
              ),
            )
          else
            const SizedBox.shrink(),
        ],
      ),
    );
  }

  Widget _buildShiftHub(BuildContext context) {
    final approvals = _approvals ??= ShiftBinding(
      approvalOnly: true,
    ).createController()..onStart();
    return ManagerShiftHubView(
      controller: approvals,
      onBack: _back,
      onOpenMine: _openMyShift,
      onOpenInvoices: _openInvoices,
    );
  }

  void _openInvoices() {
    if (!Get.find<SessionGuard>().allowAction()) return;
    final invoices = _invoices ??= InvoiceBinding.createController()..onStart();
    _shiftKey.currentState?.push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: AppPages.invoices),
        builder: (_) => BaseNetworkRefresh(
          controller: invoices,
          refresh: invoices.reload,
          child: ManagerInvoiceHistory(controller: invoices),
        ),
      ),
    );
  }

  Future<void> _openMyShift() async {
    final shift = _shift ??= ShiftBinding().createController()..onStart();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (route) => ShiftPage(
          tabController: shift,
          onLeave: () => Navigator.of(route).pop(),
        ),
      ),
    );
    if (shift.screen.value == ShiftScreen.result) await shift.loadCurrent();
  }

  Widget _buildReport(BuildContext context) {
    _report ??= SalesReportBinding.createController()..onStart();
    return SalesReportPage(
      tabController: _report,
      onBack: _back,
      onCheckStock: () => _openInventory(StockTab.batches),
    );
  }

  void _setTab(DashboardDestination tab) {
    if (_selected == tab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _selected = tab;
      _visited.add(tab);
    });
  }

  void _selectTab(DashboardDestination tab) {
    if (!Get.find<SessionGuard>().allowAction()) return;
    if (tab == DashboardDestination.inventory) {
      if (_selected == tab && !_showingProducts.value) return;
      _openInventory(StockTab.batches);
      return;
    }
    if (tab == DashboardDestination.shifts) _refreshApprovals();
    _setTab(tab);
  }

  void _refreshApprovals() {
    final approvals = _approvals;
    if (approvals?.screen.value == ShiftScreen.pending) {
      approvals?.showPending();
    }
  }

  void _openDestination(DashboardDestination destination) {
    if (!Get.find<SessionGuard>().allowAction()) return;
    switch (destination) {
      case DashboardDestination.catalog:
        _openCatalog();
      case DashboardDestination.inventory:
        _openInventory(StockTab.batches);
      case DashboardDestination.inventoryImport:
        _openImport(context);
      case DashboardDestination.shifts:
        _openMyShift();
      case DashboardDestination.reports:
        _setTab(destination);
      default:
        widget.onOpenDestination(destination);
    }
  }

  void _openCatalog() {
    _stockKey.currentState?.popUntil((route) => route.isFirst);
    _products ??= ProductBinding.createController()..onStart();
    _showingProducts.value = true;
    _setTab(DashboardDestination.inventory);
  }

  Future<void> _openImport(BuildContext context, {int? productId}) async {
    final batchId = await Get.toNamed<Object?>(
      AppPages.inventoryImport,
      arguments: productId,
    );
    if (!mounted) return;
    if (batchId is StockDestination) _showStockDestination(batchId);
    if (batchId is int) {
      BaseSnackBar.success(
        this.context,
        '${ProductStrings.imported} #$batchId',
      );
    }
    if (batchId == null) return;
    final inventory = _inventory;
    if (inventory != null && !inventory.isClosed) {
      await inventory.load(section: StockTab.batches);
    }
  }

  Future<void> _openStocktake() async {
    if (!Get.find<SessionGuard>().allowAction()) return;
    final inventory = _inventory ??= InventoryBinding.createController()
      ..onStart();
    final destination = await Navigator.of(context).push<StockDestination>(
      MaterialPageRoute(
        builder: (_) => ManagerBatchPickerPage(controller: inventory),
      ),
    );
    if (mounted && destination != null) _showStockDestination(destination);
  }

  void _showStockDestination(StockDestination destination) {
    switch (destination) {
      case StockDestination.overview:
        _setTab(DashboardDestination.overview);
      case StockDestination.warehouse:
        _openInventory(StockTab.batches);
      case StockDestination.movements:
        _openInventory(StockTab.movements);
    }
  }

  void _openInventory(StockTab tab, {bool fromProducts = false}) {
    if (fromProducts) FocusManager.instance.primaryFocus?.unfocus();
    final inventory = _inventory;
    if (inventory == null) {
      _inventory = InventoryBinding.createController(tab: tab)..onStart();
    } else if (inventory.tab.value != tab) {
      inventory.load(section: tab);
    }
    _returnToProducts = fromProducts;
    _showingProducts.value = false;
    _setTab(DashboardDestination.inventory);
  }

  Future<void> _back() async {
    final from = _selected;
    final navigator = switch (from) {
      DashboardDestination.inventory => _stockKey.currentState,
      DashboardDestination.shifts => _shiftKey.currentState,
      DashboardDestination.reports => _reportKey.currentState,
      _ => null,
    };
    if (navigator != null && await navigator.maybePop()) return;
    if (!mounted || _selected != from) return;
    if (from == DashboardDestination.inventory && !_showingProducts.value) {
      final inventory = _inventory;
      if (inventory != null &&
          !inventory.isClosed &&
          inventory.tab.value == StockTab.low &&
          !_returnToProducts) {
        inventory.load(section: StockTab.batches);
        return;
      }
      if (_returnToProducts) {
        _returnToProducts = false;
        _showingProducts.value = true;
        return;
      }
    }
    _showHome();
  }

  void _showHome() => _setTab(DashboardDestination.overview);
}
