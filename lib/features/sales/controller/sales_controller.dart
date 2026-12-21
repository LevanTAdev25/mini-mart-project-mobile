import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/repository/product_repository.dart';
import 'package:mini_mart_flutter/features/sales/model/sale.dart';
import 'package:mini_mart_flutter/features/sales/repository/sales_repository.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/features/shift/repository/shift_repository.dart';

class SalesController extends BaseGetxController {
  SalesController(
    this._sales,
    this._products,
    this._shifts,
    this._auth,
    this._session,
  ) : _accountId = _auth.getToken()?.user?.id;

  final SalesRepository _sales;
  final ProductRepository _products;
  final ShiftRepository _shifts;
  final AuthService _auth;
  final SessionGuard _session;
  final int? _accountId;
  final _stockByProduct = <int, int?>{};

  final products = <Product>[].obs;
  final cart = <int, SaleLine>{}.obs;
  final shiftId = RxnInt();
  final pending = Rxn<SaleAttempt>();
  final loadError = RxnString();
  final checkoutError = RxnString();
  final query = ''.obs;

  bool get canAct {
    final user = _auth.getToken()?.user;
    return _accountId != null &&
        user?.id == _accountId &&
        DashboardAccess.fromRole(user?.role).canSell &&
        _session.allowAction();
  }

  int get count => cart.values.fold(0, (sum, line) => sum + line.quantity);
  int get total => cart.values.fold(0, (sum, line) => sum + line.total);

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    if (isShowLoading.value || isLoadingOverlay.value) return;
    if (!canAct) {
      loadError.value = SalesStrings.loadError;
      return;
    }
    isShowLoading.value = true;
    loadError.value = null;
    try {
      pending.value = await _sales.pending(_accountId!);
      if (isClosed || pending.value != null) return;
      final shift = await _shifts.current();
      final available = shift == null
          ? const <Product>[]
          : await _products.activeProducts();
      if (isClosed) return;
      if (shiftId.value != shift?.id) cart.clear();
      shiftId.value = shift?.id;
      _setProducts(available);
    } catch (failure) {
      if (!isClosed) loadError.value = message(failure, SalesStrings.loadError);
    } finally {
      if (!isClosed) isShowLoading.value = false;
    }
  }

  List<Product> get visibleProducts {
    final term = query.value.trim().toLowerCase();
    return products
        .where(
          (product) =>
              product.name.toLowerCase().contains(term) ||
              product.sku.toLowerCase().contains(term) ||
              product.units.any(
                (unit) => unit.barcode?.toLowerCase().contains(term) ?? false,
              ),
        )
        .toList(growable: false);
  }

  Future<Product> lookup(String code) async {
    final product = await _products.findBarcode(code);
    _stockByProduct[product.id] = product.availableBaseQty;
    return product;
  }

  String? add(Product product, ProductUnit unit) {
    if (!canAct ||
        shiftId.value == null ||
        pending.value != null ||
        isShowLoading.value ||
        isLoadingOverlay.value) {
      return SalesStrings.addUnavailable;
    }
    final current = cart[unit.id];
    final line = SaleLine(
      current?.product ?? product,
      current?.unit ?? unit,
      (current?.quantity ?? 0) + 1,
    );
    final quantity = (_cartBaseQuantities()[product.id] ?? 0) + line.unit.rate;
    final stockError = _stockError(product.id, quantity);
    if (stockError != null) return stockError;
    if (!ShiftCash.isValidAmount(total + line.unitPrice)) {
      return SalesStrings.maxTotal;
    }
    cart[unit.id] = line;
    return null;
  }

  Map<int, int> _cartBaseQuantities() {
    final quantities = <int, int>{};
    for (final line in cart.values) {
      final productId = line.product.id;
      quantities[productId] =
          (quantities[productId] ?? 0) + line.quantity * line.unit.rate;
    }
    return quantities;
  }

  String? _stockError(int productId, int quantity) {
    final available = _stockByProduct[productId];
    if (available == null) return SalesStrings.stockUnavailable;
    if (quantity > available) return SalesStrings.insufficientStock;
    return null;
  }

  void _setProducts(List<Product> available) {
    _stockByProduct
      ..clear()
      ..addEntries(available.map((p) => MapEntry(p.id, p.availableBaseQty)));
    products.assignAll(available);
  }

  void remove(SaleLine line) {
    if (pending.value != null || isLoadingOverlay.value) return;
    final current = cart[line.unit.id];
    if (current == null) return;
    if (current.quantity == 1) {
      cart.remove(current.unit.id);
      return;
    }
    cart[current.unit.id] = SaleLine(
      current.product,
      current.unit,
      current.quantity - 1,
    );
  }

  int? amountDue(String discount) {
    final value = discount.trim().isEmpty ? 0 : ShiftCash.parseInput(discount);
    if (value == null || value > total) return null;
    return total - value;
  }

  Future<SaleReceipt?> submit(
    SalePayment method, {
    int? cash,
    String discount = '',
  }) async {
    if (!canAct || isLoadingOverlay.value || isShowLoading.value) return null;
    final existing = pending.value;
    if (existing != null) return _send(existing, saved: true);
    final shift = shiftId.value;
    if (shift == null || cart.isEmpty || !ShiftCash.isValidAmount(total)) {
      return null;
    }
    for (final item in _cartBaseQuantities().entries) {
      final error = _stockError(item.key, item.value);
      if (error == null) continue;
      checkoutError.value = error;
      return null;
    }
    final due = amountDue(discount);
    if (due == null) {
      checkoutError.value = SalesStrings.discountError;
      return null;
    }
    if (method == SalePayment.split &&
        (cash == null || cash <= 0 || cash >= due)) {
      checkoutError.value = SalesStrings.splitHint;
      return null;
    }
    final attempt = SaleAttempt.create(
      shift,
      cart.values,
      _payments(method, cash, due),
      discount: total - due,
    );
    return _send(attempt, saved: false);
  }

  List<Map<String, Object>> _payments(
    SalePayment payment,
    int? cash,
    int total,
  ) {
    final (cashTotal, bankTotal) = switch (payment) {
      SalePayment.cash => (total, 0),
      SalePayment.bank => (0, total),
      SalePayment.split => (cash!, total - cash),
    };
    return [
      if (payment != SalePayment.bank)
        {'method': 'CASH', 'amount': ShiftCash.toJson(cashTotal)},
      if (payment != SalePayment.cash)
        {'method': 'BANK', 'amount': ShiftCash.toJson(bankTotal)},
    ];
  }

  Future<SaleReceipt?> _send(SaleAttempt attempt, {required bool saved}) async {
    isLoadingOverlay.value = true;
    checkoutError.value = null;
    try {
      if (!saved) await _sales.save(_accountId!, attempt);
      pending.value = attempt;
      if (!canAct) return null;
      final receipt = await _sales.checkout(attempt);
      await _sales.clear(_accountId!);
      pending.value = null;
      cart.clear();
      return receipt;
    } catch (failure) {
      await _handleCheckoutFailure(failure);
      return null;
    } finally {
      isLoadingOverlay.value = false;
    }
  }

  Future<void> _handleCheckoutFailure(Object failure) async {
    final status = failure is DioException
        ? failure.response?.statusCode
        : null;
    final hadPending = pending.value != null;
    if (hadPending && const {400, 404, 409, 422}.contains(status)) {
      await _clearRejected();
    }
    final fallback = hadPending
        ? SalesStrings.submitError
        : SalesStrings.saveError;
    if (status != 409 && status != 404) {
      checkoutError.value = message(failure, fallback);
      return;
    }

    final conflict = message(
      failure,
      status == 404 ? StringValue.apiNotFound : StringValue.apiConflict,
    );
    try {
      final available = await _products.activeProducts();
      if (isClosed) return;
      _setProducts(available);
      checkoutError.value = conflict;
    } catch (_) {
      if (!isClosed) {
        checkoutError.value = '$conflict ${SalesStrings.stockRefreshError}';
      }
    }
  }

  Future<void> _clearRejected() async {
    try {
      await _sales.clear(_accountId!);
      pending.value = null;
    } catch (_) {
      // Retain the original key until its locally stored attempt can be cleared.
    }
  }

  static String message(Object error, String fallback) =>
      error is BaseErrorResponse
      ? error.serverMessage ?? error.message ?? fallback
      : fallback;
}
