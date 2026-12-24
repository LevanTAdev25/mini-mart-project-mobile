import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'controller/inventory_controller.dart';
import 'model/stock.dart';
import 'repository/inventory_repository.dart';

class InventoryBinding extends Bindings {
  static InventoryController createController({
    StockTab tab = StockTab.batches,
  }) =>
      InventoryController(InventoryRepository(BaseApi().dio), initialTab: tab);

  @override
  void dependencies() {
    final arguments = Get.arguments;
    final initialTab = arguments is StockTab ? arguments : StockTab.batches;
    Get.lazyPut(() => createController(tab: initialTab));
  }
}
