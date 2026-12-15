import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/routes/session_middleware.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/product/repository/product_repository.dart';
import 'package:mini_mart_flutter/features/sales/controller/sales_controller.dart';
import 'package:mini_mart_flutter/features/sales/repository/sales_repository.dart';
import 'package:mini_mart_flutter/features/shift/repository/shift_repository.dart';

class SalesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() {
      final dio = BaseApi().dio;
      return SalesController(
        SalesRepository(dio),
        ProductRepository(dio),
        ShiftRepository(dio),
        Get.find(),
        Get.find(),
      );
    });
  }
}

class SalesMiddleware extends SessionMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final redirect = super.redirect(route);
    if (redirect != null) return redirect;
    final role = Get.find<AuthService>().getToken()?.user?.role;
    if (DashboardAccess.fromRole(role).canManageShifts) return null;
    return const RouteSettings(name: AppPages.dashboard);
  }
}
