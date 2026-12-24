import 'package:mini_mart_flutter/features/shift/repository/shift_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/routes/session_middleware.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/features/invoice/repository/invoice_repository.dart';

class InvoiceBinding extends Bindings {
  InvoiceBinding({this.detail = false});
  final bool detail;

  @override
  void dependencies() {
    final id = detail ? Get.arguments as String? ?? '' : null;
    final access = DashboardAccess.fromRole(
      Get.find<AuthService>().getToken()?.user?.role,
    );
    Get.lazyPut(
      () => InvoiceController(
        InvoiceRepository(BaseApi().dio),
        orderId: id,
        canRefund: access.canSupervise,
        canRefundCash: access == DashboardAccess.manager,
        cashierShifts: !detail && access == DashboardAccess.cashier
            ? ShiftRepository(BaseApi().dio)
            : null,
      ),
      tag: detail ? AppPages.invoiceDetail : null,
    );
  }
}

class InvoiceMiddleware extends SessionMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final redirect = super.redirect(route);
    if (redirect != null) return redirect;
    final role = Get.find<AuthService>().getToken()?.user?.role;
    if (DashboardAccess.fromRole(role) != DashboardAccess.unknown) return null;
    return const RouteSettings(name: AppPages.dashboard);
  }
}
