import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/routes/session_middleware.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/repository/product_repository.dart';

class ProductBinding extends Bindings {
  ProductBinding({this.tag});

  final String? tag;

  static ProductController createController({bool forImport = false}) =>
      ProductController(
        ProductRepository(BaseApi().dio),
        _access,
        Get.find(),
        forImport: forImport,
      );

  @override
  void dependencies() => Get.lazyPut(
    () => createController(forImport: tag == AppPages.inventoryImport),
    tag: tag,
  );
}

class SupervisorMiddleware extends SessionMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final redirect = super.redirect(route);
    if (redirect != null) return redirect;
    if (_access.canSupervise) return null;
    return const RouteSettings(name: AppPages.dashboard);
  }
}

DashboardAccess get _access =>
    DashboardAccess.fromRole(Get.find<AuthService>().getToken()?.user?.role);
