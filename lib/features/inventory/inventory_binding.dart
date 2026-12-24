import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'controller/inventory_controller.dart';
import 'model/stock.dart';
import 'repository/inventory_repository.dart';

class InventoryBinding extends Bindings {
  static InventoryController createController({
    StockTab tab = StockTab.batches,
    int? productId,
    String? productName,
  }) => InventoryController(
    InventoryRepository(BaseApi().dio),
    initialTab: tab,
    initialProductId: productId,
    initialProductName: productName,
  );

  @override
  void dependencies() {
    final arguments = Get.arguments;
    final initialTab = switch (arguments) {
      final StockTab tab => tab,
      final InventoryArgs args => args.tab,
      _ => StockTab.batches,
    };
    final productId = arguments is InventoryArgs ? arguments.productId : null;
    final productName = arguments is InventoryArgs
        ? arguments.productName
        : null;
    Get.lazyPut(
      () => createController(
        tab: initialTab,
        productId: productId,
        productName: productName,
      ),
    );
  }
}
