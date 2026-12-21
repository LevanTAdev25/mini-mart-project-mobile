import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'controller/inventory_controller.dart';
import 'repository/inventory_repository.dart';

class InventoryBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(
    () => InventoryController(InventoryRepository(BaseApi().dio)),
  );
}
