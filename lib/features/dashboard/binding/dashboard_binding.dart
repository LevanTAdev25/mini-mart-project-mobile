import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/features/dashboard/controller/dashboard_controller.dart';
import 'package:mini_mart_flutter/features/dashboard/repository/dashboard_repository.dart';

class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DashboardRepository>(() => DashboardRepository(BaseApi().dio));
    Get.lazyPut<DashboardController>(
      () => DashboardController(Get.find(), Get.find()),
    );
  }
}
