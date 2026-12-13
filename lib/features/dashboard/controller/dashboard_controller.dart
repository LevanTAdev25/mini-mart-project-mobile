import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/dashboard/repository/dashboard_repository.dart';

enum DashboardShiftStatus { loading, closed, open, error }

class DashboardController extends BaseGetxController {
  DashboardController(this._repository, AuthService authService)
    : access = DashboardAccess.fromRole(authService.getToken()?.user?.role);

  final DashboardRepository _repository;
  final DashboardAccess access;
  final _shiftStatus = DashboardShiftStatus.loading.obs;
  bool _isLoadingShift = false;
  String shiftError = StringValue.dashboardShiftError;

  DashboardShiftStatus get shiftStatus => _shiftStatus.value;

  @override
  void onInit() {
    super.onInit();
    loadShift();
  }

  Future<void> loadShift() async {
    if (isClosed || !access.canManageShifts || _isLoadingShift) return;
    _isLoadingShift = true;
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
    } finally {
      _isLoadingShift = false;
    }
  }

  void _showShiftError(String message) {
    if (isClosed) return;
    shiftError = message;
    _shiftStatus.value = DashboardShiftStatus.error;
  }
}
