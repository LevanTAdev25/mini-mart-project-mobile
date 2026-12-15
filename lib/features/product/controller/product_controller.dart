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
  ProductController(this._repository, this.access, this._session);

  final ProductRepository _repository;
  final DashboardAccess access;
  final SessionGuard _session;
  final products = <Product>[].obs;
  final loadError = RxnString();
  final query = ''.obs;

  bool get canManage => access.canManageProducts;
  bool get hasSession => _session.allowAction();

  List<Product> get visibleProducts {
    final term = query.value.trim().toLowerCase();
    return products
        .where((product) {
          return product.name.toLowerCase().contains(term) ||
              product.sku.toLowerCase().contains(term) ||
              product.units.any(
                (unit) => unit.barcode?.toLowerCase().contains(term) ?? false,
              );
        })
        .toList(growable: false);
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    if (isShowLoading.value || !hasSession) return;
    isShowLoading.value = true;
    loadError.value = null;
    try {
      final data = await _repository.activeProducts();
      if (!isClosed) products.assignAll(data);
    } catch (error) {
      if (!isClosed) {
        loadError.value = messageFor(error, ProductStrings.loadError);
      }
    } finally {
      if (!isClosed) isShowLoading.value = false;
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
    if (!isClosed) products.assignAll(data);
    return data.firstWhereOrNull((product) => product.id == match.id) ?? match;
  }

  Future<Product> create(
    String name,
    String sku,
    String baseUnit,
    List<Map<String, Object?>> units,
  ) async {
    final product = await _repository.create({
      'name': name,
      'sku': sku,
      'base_unit': baseUnit,
      'units': units,
    });
    if (!isClosed) products.add(product);
    return product;
  }

  Future<Product> saveDetails(Product product, String name, String sku) async {
    final updated = await _repository.update(product, {
      if (name != product.name) 'name': name,
      if (sku != product.sku) 'sku': sku,
    });
    return _replace(updated);
  }

  Future<void> deactivate(Product product) async {
    await _repository.update(product, {'is_active': false});
    if (!isClosed) products.removeWhere((item) => item.id == product.id);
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
    if (error is! BaseErrorResponse) return fallback;
    return error.serverMessage ?? error.message ?? fallback;
  }
}
