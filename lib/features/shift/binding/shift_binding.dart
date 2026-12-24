import 'package:flutter/widgets.dart';
import 'package:mini_mart_flutter/features/employee_account/repository/employee_account_repository.dart';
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

  ShiftController createController() => ShiftController(
    ShiftRepository(BaseApi().dio),
    canApprove: _access.canSupervise,
    userId: Get.find<AuthService>().getToken()?.user?.id,
    approvalOnly: approvalOnly,
  );

  @override
  void dependencies() {
    final tag = approvalOnly ? AppPages.shiftApproval : null;
    Get.lazyPut(createController, tag: tag);
  }
}

class ShiftMiddleware extends SessionMiddleware {
  ShiftMiddleware({this.approvalOnly = false, this.history = false});
  final bool history;

  final bool approvalOnly;

  @override
  RouteSettings? redirect(String? route) {
    final redirect = super.redirect(route);
    if (redirect != null) return redirect;
    final access = _access;
    if (!history && !approvalOnly && access == DashboardAccess.admin) {
      return const RouteSettings(name: AppPages.shiftHistory);
    }
    if (approvalOnly ? access.canSupervise : access.canManageShifts) {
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
        employees: _access.canSupervise
            ? EmployeeAccountRepository(BaseApi().dio)
            : null,
      ),
    );
  }
}

DashboardAccess get _access =>
    DashboardAccess.fromRole(Get.find<AuthService>().getToken()?.user?.role);
