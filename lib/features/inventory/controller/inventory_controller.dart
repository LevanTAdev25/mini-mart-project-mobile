import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import '../model/stock.dart';
import '../repository/inventory_repository.dart';

class InventoryController extends BaseGetxController {
  InventoryController(this._repository);
  final InventoryRepository _repository;
  final tab = StockTab.batches.obs, filter = 0.obs;
  final rows = <StockRow>[].obs;
  final error = RxnString();
  final more = false.obs;
  int _page = 0;
  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load({
    StockTab? section,
    int? selection,
    bool next = false,
  }) async {
    if (isShowLoading.value || isClosed) return;
    isShowLoading.value = true;
    if (section != null) tab.value = section;
    if (selection != null) filter.value = selection;
    if (!next) {
      _page = 0;
      rows.clear();
      more.value = false;
    }
    error.value = null;
    try {
      final data = await _repository.load(tab.value, _page + 1, filter.value);
      if (isClosed) return;
      rows.addAll(data.rows);
      more.value = data.more;
      _page++;
    } catch (e) {
      error.value = ProductController.messageFor(e, StockStrings.error);
    } finally {
      isShowLoading.value = false;
    }
  }

  Future<String?> adjust(
    StockRow row,
    String kind,
    int delta,
    String note,
  ) async {
    if (isLoadingOverlay.value || isClosed) return null;
    isLoadingOverlay.value = true;
    try {
      await _repository.adjust(row, kind, delta, note);
      return StockStrings.done;
    } catch (e) {
      return ProductController.messageFor(e, StockStrings.verify);
    } finally {
      await load();
      isLoadingOverlay.value = false;
    }
  }
}
