import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/dashboard/model/manager_home_summary.dart';
import 'package:mini_mart_flutter/features/dashboard/repository/dashboard_repository.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';

enum DashboardShiftStatus { loading, closed, open, error }

class DashboardController extends BaseGetxController {
  DashboardController(this._repository, this._authService)
    : access = DashboardAccess.fromRole(_authService.getToken()?.user?.role);

  final DashboardRepository _repository;
  final AuthService _authService;
  final DashboardAccess access;
  static const _minRefreshDuration = Duration(milliseconds: 1200);
  final _shiftStatus = DashboardShiftStatus.loading.obs;
  DashboardShift? _currentShift;
  int? get currentShiftId => _currentShift?.id;
  int? get expectedCash => _currentShift?.expected;
  int? get openingCash => _currentShift?.opening;
  int? get cashChange {
    final expected = expectedCash;
    final opening = openingCash;
    if (expected == null || opening == null) return null;
    return expected - opening;
  }

  final recentOrders = Rxn<List<Invoice>>();
  final recentFailed = false.obs;
  int _recentRequest = 0;
  final _cashierName = StringValue.employeeCashier.obs;
  final _managerRefreshing = false.obs;
  final managerSummary = const ManagerHomeSummary().obs;
  final managerLoading = false.obs;
  final chartRange = ManagerChartRange.sevenDays.obs;
  final selectedChartIndex = 0.obs;
  final chartLoading = false.obs;
  final sevenDayBars = <RevenueBarPoint>[].obs;
  final sixMonthBars = <RevenueBarPoint>[].obs;
  Future<void>? _shiftLoad;
  Future<void>? _recentLoad;
  Future<void>? _cashierNameLoad;
  bool _cashierRefreshing = false;
  bool get cashierLoading =>
      _cashierRefreshing || _shiftLoad != null || _cashierNameLoad != null;
  bool _loadedSixMonths = false;
  String shiftError = StringValue.dashboardShiftError;

  DashboardShiftStatus get shiftStatus => _shiftStatus.value;
  String get cashierName => _cashierName.value;
  String get cashierInitials =>
      ManagerHomeSummary(displayName: cashierName).initials;
  bool get managerRefreshing => _managerRefreshing.value;

  List<RevenueBarPoint> get activeChartBars =>
      chartRange.value == ManagerChartRange.sevenDays
      ? sevenDayBars
      : sixMonthBars;

  Future<void> refreshManagerHome() async {
    if (isClosed ||
        access != DashboardAccess.manager ||
        _managerRefreshing.value) {
      return;
    }
    _managerRefreshing.value = true;
    try {
      await Future.wait<void>([
        loadManagerHome(),
        loadShift(),
        Future<void>.delayed(_minRefreshDuration),
      ]);
    } finally {
      if (!isClosed) _managerRefreshing.value = false;
    }
  }

  /// Completes once the home screen has the data of its first load.
  late final Future<void> initialLoad;

  @override
  void onInit() {
    super.onInit();
    initialLoad = Future.wait<void>([
      loadShift().then((_) => _recentLoad),
      if (access == DashboardAccess.cashier) _loadCashierName(),
      if (access == DashboardAccess.manager) loadManagerHome(),
    ]);
  }

  Future<void> refreshCashierHome() async {
    if (isClosed || access != DashboardAccess.cashier || _cashierRefreshing) {
      return;
    }
    _cashierRefreshing = true;
    try {
      await Future.wait([
        loadShift(),
        _loadCashierName(refresh: true),
        Future<void>.delayed(_minRefreshDuration),
      ]);
      await _recentLoad;
    } finally {
      _cashierRefreshing = false;
    }
  }

  Future<void> loadShift() {
    if (isClosed || !access.canSell) return Future.value();
    return _shiftLoad ??= _fetchShift().whenComplete(() => _shiftLoad = null);
  }

  Future<void> _fetchShift() async {
    _shiftStatus.value = DashboardShiftStatus.loading;
    _recentLoad = null;
    final request = ++_recentRequest;
    recentOrders.value = null;
    recentFailed.value = false;
    try {
      final shift = await _repository.currentShift();
      if (isClosed) return;
      _currentShift = shift;
      final shiftId = shift?.id;
      _shiftStatus.value = shiftId != null
          ? DashboardShiftStatus.open
          : DashboardShiftStatus.closed;
      if (access == DashboardAccess.cashier && shiftId != null) {
        _recentLoad = _loadRecentOrders(shiftId, request);
      }
    } on BaseErrorResponse catch (error) {
      _showShiftError(error.message ?? StringValue.dashboardShiftError);
    } catch (_) {
      _showShiftError(StringValue.dashboardShiftError);
    }
  }

  Future<void> _loadRecentOrders(int shiftId, int request) async {
    final orders = await _safe(() => _repository.recentOrders(shiftId));
    if (isClosed || request != _recentRequest) return;
    if (orders == null) {
      recentFailed.value = true;
      return;
    }
    recentOrders.value = orders;
    await Future.wait(
      orders.asMap().entries.map((entry) async {
        final order = entry.value;
        final detail = await _safe(() => _repository.invoiceDetail(order.id));
        if (isClosed || request != _recentRequest || detail == null) return;
        if (detail.shiftId != shiftId) return;
        recentOrders.value = [...recentOrders.value!]..[entry.key] = detail;
      }),
    );
  }

  Future<void> loadManagerHome() async {
    if (isClosed || access != DashboardAccess.manager || managerLoading.value) {
      return;
    }
    managerLoading.value = true;
    final now = DateTime.now();
    final results = await Future.wait<Object?>([
      _safe(_fetchDisplayName),
      _safe(() => _repository.fetchSevenDaysSales(now)),
      _safe(_repository.fetchPendingShifts),
      _safe(() => _repository.fetchExpiringAlert(now)),
      _safe(_repository.fetchLowStockAlert),
    ]);
    if (isClosed) return;
    final sales = results[1] as SevenDaysSalesResult?;
    final pending = (results[2] as List<PendingShift>?) ?? const [];
    sevenDayBars.assignAll(sales?.bars ?? const []);
    _loadedSixMonths = false;
    if (chartRange.value == ManagerChartRange.sevenDays) {
      selectedChartIndex.value = sevenDayBars.isEmpty
          ? 0
          : sevenDayBars.length - 1;
    }
    managerSummary.value = ManagerHomeSummary(
      displayName: (results[0] as String?) ?? managerSummary.value.displayName,
      metrics: sales?.today ?? const ManagerTodayMetrics(),
      pendingShift: pending.isEmpty ? null : pending.first,
      pendingShiftCount: pending.length,
      expiring: results[3] as ExpiringAlert?,
      lowStock: results[4] as LowStockAlert?,
    );
    managerLoading.value = false;
    if (chartRange.value == ManagerChartRange.sixMonths) {
      await _loadSixMonths();
    }
  }

  Future<void> selectChartRange(ManagerChartRange range) async {
    if (isClosed || chartRange.value == range) return;
    chartRange.value = range;
    if (range == ManagerChartRange.sixMonths && !_loadedSixMonths) {
      await _loadSixMonths();
      return;
    }
    final bars = activeChartBars;
    selectedChartIndex.value = bars.isEmpty ? 0 : bars.length - 1;
  }

  void selectChartBar(int index) {
    final bars = activeChartBars;
    if (index < 0 || index >= bars.length) return;
    selectedChartIndex.value = index;
  }

  Future<void> _loadSixMonths() async {
    if (isClosed || chartLoading.value) return;
    chartLoading.value = true;
    final bars = await _safe(
      () => _repository.fetchSixMonthsSales(DateTime.now()),
    );
    if (isClosed) return;
    sixMonthBars.assignAll(bars ?? const []);
    _loadedSixMonths = bars != null;
    if (chartRange.value == ManagerChartRange.sixMonths) {
      selectedChartIndex.value = sixMonthBars.isEmpty
          ? 0
          : sixMonthBars.length - 1;
    }
    chartLoading.value = false;
  }

  Future<void> _loadCashierName({bool refresh = false}) => _cashierNameLoad ??=
      _updateCashierName(refresh).whenComplete(() => _cashierNameLoad = null);

  Future<void> _updateCashierName(bool refresh) async {
    final name = await _safe(refresh ? _profileName : _fetchDisplayName);
    if (isClosed || name == null || name.isEmpty) return;
    _cashierName.value = name;
  }

  Future<String> _fetchDisplayName() async {
    final user = _authService.getToken()?.user;
    final name = user?.fullName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    final username = user?.username?.trim() ?? '';
    if (username.isNotEmpty) return username;
    return _profileName();
  }

  Future<String> _profileName() async {
    final profile = await _authService.profile();
    final fullName = (profile['fullName'] as String?)?.trim() ?? '';
    if (fullName.isNotEmpty) return fullName;
    return (profile['username'] as String?)?.trim() ?? '';
  }

  Future<T?> _safe<T>(Future<T?> Function() run) async {
    try {
      return await run();
    } catch (_) {
      return null;
    }
  }

  void _showShiftError(String message) {
    if (isClosed) return;
    shiftError = message;
    _shiftStatus.value = DashboardShiftStatus.error;
  }
}
