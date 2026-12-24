import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/routes/session_middleware.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/employee_account/controller/employee_account_controller.dart';
import 'package:mini_mart_flutter/features/employee_account/repository/employee_account_repository.dart';

class EmployeeAccountBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => EmployeeAccountRepository(BaseApi().dio));
    final admin = Get.find<AuthService>().getToken()?.user?.role == 'ADMIN';
    Get.lazyPut(() => EmployeeAccountController(Get.find(), admin: admin));
  }
}

class EmployeeAccountMiddleware extends SessionMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final redirect = super.redirect(route);
    if (redirect != null) return redirect;
    final role = Get.find<AuthService>().getToken()?.user?.role;
    final access = DashboardAccess.fromRole(role);
    if (access.canSupervise) return null;
    return const RouteSettings(name: AppPages.dashboard);
  }
}
