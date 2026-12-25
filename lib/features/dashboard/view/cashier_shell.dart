part of 'dashboard.dart';

class CashierShell extends StatefulWidget {
  const CashierShell({super.key});

  @override
  State<CashierShell> createState() => _CashierShellState();
}

class _CashierShellState extends State<CashierShell> {
  static const _tabs = [
    CashierTab.home,
    CashierTab.sales,
    CashierTab.orders,
    CashierTab.profile,
  ];
  final _visited = {CashierTab.home};
  final _home = GlobalKey<NavigatorState>();
  final _profile = GlobalKey<NavigatorState>();
  final _sales = GlobalKey<SalesPageState>();
  final _dashboard = Get.find<DashboardController>();
  CashierTab _selected = CashierTab.home;
  bool _childOpen = false;
  bool _ordersDirty = false;
  bool _salesDirty = false;
  bool _refreshHome = false;

  NavigatorState? get _navigator =>
      (_selected == CashierTab.profile ? _profile : _home).currentState;

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: _selected == CashierTab.home && !_childOpen,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _back();
    },
    child: BaseWidget(
      safeTop: false,
      safeBottom: false,
      resizeToAvoidBottomInset: false,
      backgroundColor: BaseColor.loginFill,
      body: _buildLayout(context),
    ),
  );

  Widget _buildLayout(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboardOpen = media.viewInsets.bottom > 0;
    final navClearance = keyboardOpen ? 0.0 : media.padding.bottom + 94;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(bottom: navClearance),
            ),
            child: IndexedStack(
              index: _tabs.indexOf(_selected),
              children: [for (final tab in _tabs) _tab(tab)],
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Offstage(
            offstage: keyboardOpen,
            child: posNavigation(_selected, _select),
          ),
        ),
      ],
    );
  }

  Widget _tab(CashierTab tab) {
    if (!_visited.contains(tab)) return const SizedBox.shrink();
    final page = switch (tab) {
      CashierTab.home => _stack(
        _home,
        CashierHomeView(
          onOpen: _open,
          onRefresh: () => _refreshShift(refreshHome: true),
          onRecentOrders: () => _select(CashierTab.orders, currentShift: true),
          onScan: () => _select(CashierTab.scan),
          onHistory: _history,
        ),
      ),
      CashierTab.profile => _stack(
        _profile,
        ProfilePage(
          onHistory: _history,
          onOrders: () => _select(CashierTab.orders),
          onBack: _back,
        ),
      ),
      CashierTab.sales => SalesPage(key: _sales, onChanged: _saleChanged),
      CashierTab.orders => const InvoiceHistoryPage(),
      CashierTab.scan => throw StateError(tab.name),
    };
    return TickerMode(
      enabled: tab == _selected,
      child: ExcludeFocus(excluding: tab != _selected, child: page),
    );
  }

  Widget _stack(GlobalKey<NavigatorState> key, Widget root) => Navigator(
    key: key,
    onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => root),
  );

  void _back() {
    if (_childOpen) {
      _navigator?.maybePop();
      return;
    }
    if (_selected != CashierTab.home) _select(CashierTab.home);
  }

  void _open(DashboardDestination destination) {
    switch (destination) {
      case DashboardDestination.sales:
        _select(CashierTab.sales);
      case DashboardDestination.invoices:
        _select(CashierTab.orders);
      case DashboardDestination.profile:
        _select(CashierTab.profile);
      case DashboardDestination.shifts:
        _shift();
      case DashboardDestination.catalog:
        _child(_catalog);
      default:
        return;
    }
  }

  void _select(CashierTab requested, {bool currentShift = false}) {
    if (!Get.find<SessionGuard>().allowAction()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (_childOpen) _navigator?.popUntil((route) => route.isFirst);
    final scan = requested == CashierTab.scan;
    final tab = scan ? CashierTab.sales : requested;
    if (tab == _selected) {
      if (scan) _sales.currentState?.requestScan();
      return;
    }
    final first = _visited.add(tab);
    _prepare(tab, first, currentShift: currentShift);
    setState(() {
      _selected = tab;
    });
    if (scan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selected == tab) _sales.currentState?.requestScan();
      });
    }
  }

  void _prepare(CashierTab tab, bool first, {required bool currentShift}) {
    if (tab == CashierTab.sales) {
      if (first) SalesBinding().dependencies();
      if (!first && _salesDirty) Get.find<SalesController>().load();
      _salesDirty = false;
      _refreshHome = true;
    }
    if (tab == CashierTab.orders) {
      if (first) InvoiceBinding().dependencies();
      if (!first && (currentShift || _ordersDirty)) {
        final orders = Get.find<InvoiceController>();
        if (currentShift) {
          orders.selectedFilter.value = InvoiceFilter.currentShift;
        }
        orders.reload();
      }
      _ordersDirty = false;
    }
    if (tab == CashierTab.home && _refreshHome) {
      _refreshShift();
      _refreshHome = false;
    }
  }

  Future<void> _refreshShift({bool refreshHome = false}) async {
    final previous = _dashboard.shiftStatus;
    await (refreshHome
        ? _dashboard.refreshCashierHome()
        : _dashboard.loadShift());
    if (!mounted || _dashboard.shiftStatus == previous) return;
    _ordersDirty = _selected != CashierTab.orders;
    _salesDirty = _selected != CashierTab.sales;
    if (!_salesDirty) Get.find<SalesController>().load();
    if (!_ordersDirty) Get.find<InvoiceController>().reload();
  }

  void _saleChanged() {
    _ordersDirty = true;
    _refreshHome = true;
  }

  Future<void> _shift() async {
    if (!Get.find<SessionGuard>().allowAction()) return;
    await showShiftSheet(context);
    if (!mounted) return;
    _salesDirty = true;
    _ordersDirty = true;
    await _dashboard.loadShift();
  }

  Widget _catalog(BuildContext context) => GetBuilder<ProductController>(
    global: false,
    init: ProductBinding.createController(),
    builder: (products) => CatalogPage(tabController: products),
  );

  void _history() {
    if (!Get.find<SessionGuard>().allowAction()) return;
    if (Get.isRegistered<ShiftHistoryController>()) {
      Get.find<ShiftHistoryController>().reload();
    } else {
      ShiftHistoryBinding().dependencies();
    }
    _child((_) => const ShiftHistoryPage());
  }

  Future<void> _child(WidgetBuilder builder) async {
    if (_childOpen || !Get.find<SessionGuard>().allowAction()) return;
    setState(() => _childOpen = true);
    await _navigator!.push<void>(MaterialPageRoute(builder: builder));
    if (mounted) setState(() => _childOpen = false);
  }
}
