import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import '../model/stock.dart';
import '../repository/inventory_repository.dart';

class InventoryController extends BaseGetxController {
  InventoryController(
    this._repository, {
    StockTab initialTab = StockTab.batches,
  }) : tab = initialTab.obs;
  final InventoryRepository _repository;
  final Rx<StockTab> tab;
  final filter = 0.obs;
  final rows = <StockRow>[].obs;
  final error = RxnString();
  final more = false.obs;
  int _page = 0;
  int _loadVersion = 0;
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
    if (isClosed) return;
    if (isShowLoading.value && (section == null || section == tab.value)) {
      return;
    }
    final version = ++_loadVersion;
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
      if (isClosed || version != _loadVersion) return;
      rows.addAll(data.rows);
      more.value = data.more;
      _page++;
    } catch (e) {
      if (!isClosed && version == _loadVersion) {
        error.value = ProductController.messageFor(e, StockStrings.error);
      }
    } finally {
      if (!isClosed && version == _loadVersion) isShowLoading.value = false;
    }
  }

  Future<({bool ok, String message})?> adjust(
    StockRow row,
    String kind,
    int delta,
    String note,
  ) async {
    if (isLoadingOverlay.value || isClosed) return null;
    isLoadingOverlay.value = true;
    try {
      await _repository.adjust(row, kind, delta, note);
      return (ok: true, message: StockStrings.done);
    } catch (e) {
      return (
        ok: false,
        message: ProductController.messageFor(e, StockStrings.verify),
      );
    } finally {
      await load();
      isLoadingOverlay.value = false;
    }
  }
}
