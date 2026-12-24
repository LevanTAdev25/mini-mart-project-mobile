import 'package:mini_mart_flutter/features/shift/model/shift.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_history.dart';
import 'package:mini_mart_flutter/features/shift/repository/shift_repository.dart';

class ShiftHistoryController extends BaseGetxController {
  ShiftHistoryController(
    this._repository, {
    required this.requiresCashierId,
    this.cashierId,
  });

  final ShiftRepository _repository;
  final bool requiresCashierId;
  final int? cashierId;
  final selectedStatus = Rxn<ShiftHistoryStatus>();
  final rows = <ShiftHistoryEntry>[].obs;
  final hasMore = false.obs;
  final error = RxnString();
  int _page = 0;
  int _request = 0;

  bool get isCashier => !requiresCashierId;
  final current = Rxn<OpenShift>();
  final currentFailed = false.obs;

  Future<void> loadCurrent() async {
    currentFailed.value = false;
    try {
      current.value = await _repository.current();
    } catch (_) {
      current.value = null;
      currentFailed.value = true;
    }
  }

  bool get loading => isShowLoading.value;

  @override
  void onInit() {
    super.onInit();
    reload();
  }

  Future<void> filterBy(ShiftHistoryStatus? status) async {
    if (selectedStatus.value == status) return;
    selectedStatus.value = status;
    await _reset();
  }

  Future<void> reload() async {
    final role = Get.find<AuthService>().getToken()?.user?.role;
    await Future.wait([
      _reset(),
      if (DashboardAccess.fromRole(role) != DashboardAccess.manager)
        loadCurrent(),
    ]);
  }

  Future<void> _reset() {
    _page = 0;
    rows.clear();
    hasMore.value = false;
    return _loadPage(1);
  }

  Future<void> loadMore() async {
    if (loading || !hasMore.value) return;
    await _loadPage(_page + 1);
  }

  Future<void> _loadPage(int page) async {
    final request = ++_request;
    final id = cashierId;
    if (requiresCashierId && (id == null || id <= 0)) {
      error.value = StringValue.shiftHistoryAccountMissing;
      return;
    }
    error.value = null;
    isShowLoading.value = true;
    try {
      final result = await _repository.history(
        page: page,
        status: selectedStatus.value,
        cashierId: requiresCashierId ? id : null,
      );
      if (!_isCurrent(request)) return;
      _page = page;
      final ids = rows.map((shift) => shift.id).toSet();
      rows.addAll(result.rows.where((shift) => ids.add(shift.id)));
      hasMore.value = result.hasMore;
    } catch (failure) {
      if (!_isCurrent(request)) return;
      error.value = failure is BaseErrorResponse
          ? failure.message ?? StringValue.shiftHistoryError
          : StringValue.shiftHistoryError;
    } finally {
      if (_isCurrent(request)) isShowLoading.value = false;
    }
  }

  bool _isCurrent(int request) => !isClosed && request == _request;
}
