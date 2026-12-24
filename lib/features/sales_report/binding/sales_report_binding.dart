import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import '../controller/sales_report_controller.dart';
import '../repository/sales_report_repository.dart';

class SalesReportBinding extends Bindings {
  static SalesReportController createController() =>
      SalesReportController(SalesReportRepository(BaseApi().dio));

  @override
  void dependencies() => Get.lazyPut(createController);
}
