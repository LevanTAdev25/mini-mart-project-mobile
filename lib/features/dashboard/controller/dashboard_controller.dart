import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/dashboard/model/manager_home_summary.dart';
import 'package:mini_mart_flutter/features/dashboard/repository/dashboard_repository.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';

enum DashboardShiftStatus { loading, closed, open, error }

class DashboardController extends BaseGetxController {
  DashboardController(this._repository, this._authService)
    : access = DashboardAccess.fromRole(_authService.getToken()?.user?.role);

  static const _minimumRefreshDuration = Duration(milliseconds: 1200);

  final DashboardRepository _repository;
  final AuthService _authService;
  final DashboardAccess access;
  final _shiftStatus = DashboardShiftStatus.loading.obs;
  final managerSummary = const ManagerHomeSummary().obs;
  final managerLoading = false.obs;
  final _managerRefreshing = false.obs;
  Future<void>? _shiftLoad;
  Future<void>? _managerLoad;
  String shiftError = StringValue.dashboardShiftError;

  DashboardShiftStatus get shiftStatus => _shiftStatus.value;
  bool get managerRefreshing => _managerRefreshing.value;

  @override
  void onInit() {
    super.onInit();
    loadShift();
    if (access == DashboardAccess.manager) loadManagerHome();
  }

  Future<void> loadShift() async {
    if (isClosed || !access.canSell) return;
    await (_shiftLoad ??= _loadShift().whenComplete(() {
      _shiftLoad = null;
    }));
  }

  Future<void> _loadShift() async {
    _shiftStatus.value = DashboardShiftStatus.loading;
    try {
      final hasOpenShift = await _repository.hasOpenShift();
      if (isClosed) return;
      _shiftStatus.value = hasOpenShift
          ? DashboardShiftStatus.open
          : DashboardShiftStatus.closed;
    } on BaseErrorResponse catch (error) {
      _showShiftError(error.message ?? StringValue.dashboardShiftError);
    } catch (_) {
      _showShiftError(StringValue.dashboardShiftError);
    }
  }

  Future<void> loadManagerHome() async {
    if (isClosed || access != DashboardAccess.manager) return;
    await (_managerLoad ??= _loadManagerHome().whenComplete(() {
      _managerLoad = null;
    }));
  }

  Future<void> refreshManagerHome() async {
    if (isClosed || access != DashboardAccess.manager || managerRefreshing) {
      return;
    }
    _managerRefreshing.value = true;
    try {
      await Future.wait([
        loadManagerHome(),
        loadShift(),
        Future<void>.delayed(_minimumRefreshDuration),
      ]);
    } finally {
      if (!isClosed) _managerRefreshing.value = false;
    }
  }

  Future<void> _loadManagerHome() async {
    managerLoading.value = true;
    try {
      final now = DateTime.now();
      final results = await Future.wait<Object?>([
        _safe(_fetchDisplayName),
        _safe(() => _repository.fetchTodayMetrics(now)),
        _safe(_repository.fetchPendingShifts),
        _safe(() => _repository.fetchExpiringAlert(now)),
        _safe(_repository.fetchLowStockAlert),
      ]);
      if (isClosed) return;
      final pending = (results[2] as List<PendingShift>?) ?? const [];
      managerSummary.value = ManagerHomeSummary(
        displayName:
            (results[0] as String?) ?? managerSummary.value.displayName,
        metrics:
            (results[1] as ManagerTodayMetrics?) ?? const ManagerTodayMetrics(),
        pendingShift: pending.isEmpty ? null : pending.first,
        pendingShiftCount: pending.length,
        expiring: results[3] as ExpiringAlert?,
        lowStock: results[4] as LowStockAlert?,
      );
    } finally {
      if (!isClosed) managerLoading.value = false;
    }
  }

  Future<String> _fetchDisplayName() async {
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
