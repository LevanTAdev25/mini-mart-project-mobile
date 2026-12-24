import 'dart:async';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/features/product/repository/product_repository.dart';

class ProductController extends BaseGetxController {
  ProductController(
    this._repository,
    this.access,
    this._session, {
    this.forImport = false,
  });
  final bool forImport;
  final more = false.obs;
  final loadingMore = false.obs;
  int _page = 0;
  int _request = 0;
  Timer? _searchTimer;

  final ProductRepository _repository;
  final DashboardAccess access;
  final SessionGuard _session;
  final products = <Product>[].obs;
  final loadError = RxnString();
  final query = ''.obs;
  final inactive = false.obs;

  bool get canManage => access.canManageProducts;
  bool get hasSession => _session.allowAction();

  List<Product> get visibleProducts {
    final term = query.value.trim().toLowerCase();
    if (term.isEmpty || _searchTimer?.isActive != true) {
      return products.toList();
    }
    return products
        .where(
          (p) =>
              p.name.toLowerCase().contains(term) ||
              p.sku.toLowerCase().contains(term) ||
              p.units.any((unit) => unit.barcode?.contains(term) ?? false),
        )
        .toList();
  }

  void search(String text) {
    query.value = text;
    _request++;
    more.value = false;
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 300), load);
  }

  @override
  void onClose() {
    _searchTimer?.cancel();
    super.onClose();
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> selectStatus(bool value) async {
    if (!canManage || isShowLoading.value || inactive.value == value) return;
    if (!hasSession || isLoadingOverlay.value) return;
    _searchTimer?.cancel();
    inactive.value = value;
    products.clear();
    await load();
  }

  Future<void> load() => _fetch(1);

  Future<void> loadMore() async {
    if (!more.value || loadingMore.value || isShowLoading.value) return;
    await _fetch(_page + 1);
  }

  Future<void> _fetch(int page) async {
    if (!hasSession || isClosed) return;
    final request = ++_request;
    bool current() => !isClosed && request == _request;
    isShowLoading.value = page == 1;
    loadingMore.value = page > 1;
    loadError.value = null;
    try {
      if (forImport) {
        final data = await _repository.activeProducts();
        if (current()) products.assignAll(data);
        return;
      }
      final data = await _repository.list(
        inactive: inactive.value,
        page: page,
        search: query.value,
      );
      if (!current()) return;
      if (page == 1) products.clear();
      final ids = products.map((p) => p.id).toSet();
      products.addAll(data.rows.where((p) => ids.add(p.id)));
      more.value = data.more;
      _page = page;
    } catch (error) {
      if (current()) {
        loadError.value = messageFor(error, ProductStrings.loadError);
      }
    } finally {
      if (current()) {
        isShowLoading.value = false;
        loadingMore.value = false;
      }
    }
  }

  Future<Product> lookup(String barcode) async {
    final match = await _repository.findBarcode(barcode);
    final existing = products.firstWhereOrNull(
      (product) => product.id == match.id,
    );
    if (existing != null &&
        existing.units.any((unit) => unit.barcode == barcode)) {
      return existing;
    }
    final data = await _repository.activeProducts();
    return data.firstWhereOrNull((product) => product.id == match.id) ?? match;
  }

  Future<bool> createOrRestore(
    String name,
    String sku,
    String baseUnit,
    List<Map<String, Object?>> units,
    Future<bool> Function(Product) confirm, {
    int threshold = 0,
  }) async {
    if (!units.any((unit) => unit['conversion_rate'] == 1)) {
      throw const FormatException(ProductStrings.baseRequired);
    }
    try {
      final product = await _repository.create({
        'name': name,
        'sku': sku,
        'base_unit': baseUnit,
        if (threshold > 0) 'min_stock_threshold': threshold,
        'units': units,
      });
      if (!isClosed) products.add(product);
      return false;
    } on BaseErrorResponse catch (error) {
      if (error.statusCode != 409 || !canManage || !hasSession) rethrow;
      final match = await _findConflict(sku, units);
      if (match == null || isClosed || !await confirm(match)) rethrow;
      await restore(match);
      return true;
    }
  }

  Future<Product?> _findConflict(
    String sku,
    List<Map<String, Object?>> units,
  ) async {
    final codes = units
        .map((unit) => unit['barcode'])
        .whereType<String>()
        .toSet();
    try {
      final stopped = await _repository.inactiveProducts();
      final candidate = uniqueConflict(stopped, sku, codes);
      if (candidate == null || isClosed) return null;
      final active = await _repository.activeProducts();
      return uniqueConflict([...stopped, ...active], sku, codes);
    } catch (_) {
      // Preserve the original conflict if the lookup cannot be verified.
      return null;
    }
  }

  static Product? uniqueConflict(
    Iterable<Product> items,
    String sku,
    Set<String> codes,
  ) {
    Product? match;
    for (final product in items) {
      if (product.sku.toLowerCase() != sku.toLowerCase() &&
          !product.units.any((unit) => codes.contains(unit.barcode))) {
        continue;
      }
      if (match != null) return null;
      match = product;
    }
    return match;
  }

  Future<Product> saveDetails(
    Product product,
    String name,
    String sku,
    int threshold,
  ) async {
    final updated = await _repository.update(product, {
      if (threshold != product.threshold) 'min_stock_threshold': threshold,
      if (name != product.name) 'name': name,
      if (sku != product.sku) 'sku': sku,
    });
    return _replace(updated);
  }

  Future<Product?> inactiveBarcode(String code) async {
    final list = more.value || query.value.isNotEmpty
        ? await _repository.inactiveProducts()
        : products;
    return list.firstWhereOrNull(
      (product) => product.units.any((unit) => unit.barcode == code),
    );
  }

  Future<void> restore(Product product) async {
    if (isClosed || !canManage || !hasSession) {
      throw StateError(ProductStrings.restoreError);
    }
    final restored = await _repository.update(product, {'is_active': true});
    if (isClosed) return;
    products.removeWhere((item) => item.id == product.id);
    if (!inactive.value) products.add(restored);
  }

  Future<void> deactivate(Product product) async {
    await _repository.update(product, {'is_active': false});
    if (!isClosed) products.removeWhere((item) => item.id == product.id);
  }

  Future<Product> addUnit(
    Product product,
    String name,
    num price,
    String? barcode,
    int rate,
  ) async {
    final unit = await _repository.addUnit(product.id, {
      'unit_name': name,
      'price': price,
      'barcode': barcode,
      'conversion_rate': rate,
    });
    return _replace(product.withUpdatedUnit(unit));
  }

  Future<Product> saveUnit(
    Product product,
    ProductUnit unit,
    String name,
    num price,
    String? barcode,
  ) async {
    final updated = await _repository.updateUnit(product.id, unit.id, {
      if (name != unit.name) 'unit_name': name,
      if (price != num.tryParse(unit.price)) 'price': price,
      if (barcode != unit.barcode) 'barcode': barcode,
    });
    return _replace(product.withUpdatedUnit(updated));
  }

  Future<int> importBatch({
    required Product product,
    required String code,
    required int quantity,
    required num price,
    DateTime? production,
    DateTime? expiry,
  }) => _repository.importBatch({
    'productId': product.id,
    'batchCode': code,
    'qty': quantity,
    'importPrice': price,
    if (production != null) 'mfgDate': ProductInput.apiDate(production),
    if (expiry != null) 'expDate': ProductInput.apiDate(expiry),
  });

  Product _replace(Product product) {
    if (isClosed) return product;
    final index = products.indexWhere((item) => item.id == product.id);
    if (index >= 0) products[index] = product;
    return product;
  }

  static String messageFor(Object error, String fallback) {
    if (error is FormatException &&
        error.message == ProductStrings.baseRequired) {
      return error.message;
    }
    if (error is! BaseErrorResponse) return fallback;
    if (error.statusCode == 409 && fallback == ProductStrings.importingError) {
      return error.serverMessage ?? ProductStrings.duplicateBatch;
    }
    return error.serverMessage ?? error.message ?? fallback;
  }
}
