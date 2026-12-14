import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/routes/session_middleware.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_controller.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_history_controller.dart';
import 'package:mini_mart_flutter/features/shift/repository/shift_repository.dart';

class ShiftBinding extends Bindings {
  ShiftBinding({this.approvalOnly = false});

  final bool approvalOnly;

  @override
  void dependencies() {
    final tag = approvalOnly ? AppPages.shiftApproval : null;
    Get.lazyPut(() => ShiftRepository(BaseApi().dio), tag: tag);
    Get.lazyPut(
      () => ShiftController(
        Get.find(tag: tag),
        canApprove: _access == DashboardAccess.manager,
        approvalOnly: approvalOnly,
      ),
      tag: tag,
    );
  }
}

class ShiftMiddleware extends SessionMiddleware {
  ShiftMiddleware({this.approvalOnly = false});

  final bool approvalOnly;

  @override
  RouteSettings? redirect(String? route) {
    final redirect = super.redirect(route);
    if (redirect != null) return redirect;
    final access = _access;
    if (approvalOnly
        ? access == DashboardAccess.manager
        : access.canManageShifts) {
      return null;
    }
    return const RouteSettings(name: AppPages.dashboard);
  }
}

class ShiftHistoryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => ShiftHistoryController(
        ShiftRepository(BaseApi().dio),
        requiresCashierId: _access == DashboardAccess.manager,
        cashierId: Get.find<AuthService>().getToken()?.user?.id,
      ),
    );
  }
}

DashboardAccess get _access =>
    DashboardAccess.fromRole(Get.find<AuthService>().getToken()?.user?.role);
