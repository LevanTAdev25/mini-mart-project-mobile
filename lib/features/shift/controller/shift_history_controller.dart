import 'package:mini_mart_flutter/features/shift/model/shift.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/features/employee_account/repository/employee_account_repository.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_history.dart';
import 'package:mini_mart_flutter/features/shift/repository/shift_repository.dart';

class ShiftHistoryController extends BaseGetxController {
  ShiftHistoryController(this._repository, {this.employees});

  final ShiftRepository _repository;
  final EmployeeAccountRepository? employees;
  final staff = <int, String>{}.obs;
  final staffFailed = false.obs;
  final cashierId = RxnInt();
  final selectedStatus = Rxn<ShiftHistoryStatus>();
  final rows = <ShiftHistoryEntry>[].obs;
  final hasMore = false.obs;
  final error = RxnString();
  int _page = 0;
  int _request = 0;

  bool get isCashier =>
      DashboardAccess.fromRole(
        Get.find<AuthService>().getToken()?.user?.role,
      ) ==
      DashboardAccess.cashier;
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
    loadStaff();
    reload();
  }

  Future<void> loadStaff() async {
    if (employees == null) return;
    staffFailed.value = false;
    try {
      final names = <int, String>{};
      for (var page = 1; !isClosed; page++) {
        final result = await employees!.list(page, null, null);
        final previous = names.length;
        for (final user in result.rows) {
          names[user.id] = user.username;
        }
        if (!result.more) break;
        if (names.length == previous) throw const FormatException();
      }
      if (!isClosed) staff.assignAll(names);
    } catch (_) {
      if (!isClosed) staffFailed.value = true;
    }
  }

  Future<bool> forceClose(
    ShiftHistoryEntry entry,
    String cash,
    String note,
  ) async {
    final actual = ShiftCash.parseInput(cash);
    if (employees == null ||
        isLoadingOverlay.value ||
        actual == null ||
        entry.status != ShiftHistoryStatus.open ||
        !rows.contains(entry)) {
      return false;
    }
    isLoadingOverlay.value = true;
    try {
      await _repository.forceClose(entry.id, actual, note);
      if (!isClosed) await reload();
      return true;
    } catch (failure) {
      if (!isClosed) {
        error.value = failure is BaseErrorResponse
            ? failure.serverMessage ??
                  failure.message ??
                  StringValue.shiftCloseError
            : StringValue.shiftCloseError;
      }
    } finally {
      if (!isClosed) isLoadingOverlay.value = false;
    }
    return false;
  }

  Future<void> filterBy(ShiftHistoryStatus? status) async {
    if (selectedStatus.value == status) return;
    selectedStatus.value = status;
    await _reset();
  }

  Future<void> refreshHistory() async {
    await Future.wait([loadStaff(), reload()]);
  }

  Future<void> reload() async {
    final role = Get.find<AuthService>().getToken()?.user?.role;
    await Future.wait([
      _reset(),
      if (DashboardAccess.fromRole(role) == DashboardAccess.cashier)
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
    error.value = null;
    isShowLoading.value = true;
    try {
      final result = await _repository.history(
        page: page,
        status: selectedStatus.value,
        cashierId: cashierId.value,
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
