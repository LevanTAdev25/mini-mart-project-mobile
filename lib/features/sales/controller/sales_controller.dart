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
  bool _sendingNewOrder = false;
  SaleAttempt? get checkoutPending =>
      isCashier && isLoadingOverlay.value && _sendingNewOrder
      ? null
      : pending.value;
  final loadError = RxnString();
  final checkoutError = RxnString();
  final query = ''.obs;

  bool get isCashier =>
      DashboardAccess.fromRole(_auth.getToken()?.user?.role) ==
      DashboardAccess.cashier;

  bool get canDiscount =>
      DashboardAccess.fromRole(_auth.getToken()?.user?.role).canSupervise;
  List<(String, int)> paid = [];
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
      loadError.value = SalesStrings.denied;
      return;
    }
    isShowLoading.value = true;
    loadError.value = null;
    var stage = SalesStrings.pendingError;
    try {
      pending.value = await _sales.pending(_accountId!);
      if (isClosed || pending.value != null) return;
      stage = SalesStrings.shiftError;
      final shift = await _shifts.current();
      stage = SalesStrings.productError;
      final available = shift == null
          ? const <Product>[]
          : await _products.activeProducts();
      if (isClosed) return;
      if (shiftId.value != shift?.id) cart.clear();
      shiftId.value = shift?.id;
      _setProducts(available);
    } catch (failure) {
      if (!isClosed) loadError.value = message(failure, stage);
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
    if (!canAct || product.units.length != 1) throw const FormatException();
    _stockByProduct[product.id] = product.availableBaseQty;
    final index = products.indexWhere((item) => item.id == product.id);
    if (index >= 0) {
      final previous = products[index];
      products[index] = Product(
        id: product.id,
        name: product.name,
        sku: product.sku,
        baseUnit: product.baseUnit,
        threshold: previous.threshold,
        availableBaseQty: product.availableBaseQty,
        units: previous.withUpdatedUnit(product.units.single).units,
      );
    }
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
    if (current != null &&
        (current.unit.price != unit.price || current.unit.rate != unit.rate)) {
      cart[unit.id] = SaleLine(product, unit, current.quantity);
      return SalesStrings.refresh;
    }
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

  Future<bool> _verifyCart(int shift) async {
    var stage = SalesStrings.shiftError;
    try {
      final current = await _shifts.current();
      if (!canAct || isClosed) return false;
      if (current?.id != shift) {
        shiftId.value = null;
        checkoutError.value = SalesStrings.shiftChanged;
        return false;
      }
      stage = SalesStrings.productError;
      final latest = await _products.activeProducts();
      if (!canAct || isClosed) return false;
      _setProducts(latest);
      return _syncPrices(latest);
    } catch (failure) {
      checkoutError.value = message(failure, stage);
      return false;
    }
  }

  bool _syncPrices(List<Product> latest) {
    final byId = {for (final product in latest) product.id: product};
    var changed = false;
    for (final line in cart.values.toList()) {
      final p = byId[line.product.id];
      final unit = p?.units.firstWhereOrNull((item) => item.id == line.unit.id);
      if (p == null || unit == null) {
        checkoutError.value = SalesStrings.discontinued;
        return false;
      }
      final updated = SaleLine(p, unit, line.quantity);
      if (updated.unitPrice == line.unitPrice && unit.rate == line.unit.rate) {
        continue;
      }
      cart[unit.id] = updated;
      changed = true;
    }
    if (changed) checkoutError.value = SalesStrings.refresh;
    return !changed;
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
    String reason = '',
  }) async {
    if (!canAct || isLoadingOverlay.value || isShowLoading.value) return null;
    final existing = pending.value;
    _sendingNewOrder = existing == null;
    isLoadingOverlay.value = true;
    checkoutError.value = null;
    try {
      if (existing != null) return await _send(existing, saved: true);
      return await _submitNew(method, cash, discount, reason);
    } finally {
      _sendingNewOrder = false;
      isLoadingOverlay.value = false;
    }
  }

  Future<SaleReceipt?> _submitNew(
    SalePayment method,
    int? cash,
    String discount,
    String reason,
  ) async {
    final shift = shiftId.value;
    if (shift == null || cart.isEmpty || !ShiftCash.isValidAmount(total)) {
      return null;
    }
    final due = amountDue(discount);
    final error = _validate(method, cash, due, reason.trim());
    if (error != null || due == null) {
      checkoutError.value = error;
      return null;
    }
    if (!await _verifyCart(shift)) return null;
    for (final item in _cartBaseQuantities().entries) {
      final error = _stockError(item.key, item.value);
      if (error == null) continue;
      checkoutError.value = error;
      return null;
    }
    final useQr = method == SalePayment.vietQr && due > 0;
    final attempt = SaleAttempt.create(
      shift,
      cart.values,
      _payments(method, cash, due),
      discount: total - due,
      reason: reason,
      useQr: useQr,
    );
    return _send(attempt, saved: false);
  }

  static String? validateSplitCash(int? cash, int due) {
    if (cash == null || cash <= 0 || cash >= due) return SalesStrings.splitHint;
    return null;
  }

  String? _validate(SalePayment method, int? cash, int? due, String reason) {
    if (due == null) return SalesStrings.discountError;
    if (due < total) {
      if (!canDiscount) return SalesStrings.managerOnly;
      if (reason.isEmpty || reason.length > 500) {
        return SalesStrings.reasonError;
      }
    }
    if (due == 0) return null;
    if (method == SalePayment.split) return validateSplitCash(cash, due);
    if (method == SalePayment.vietQr && ShiftCash.toJson(due) is! int) {
      return SalesStrings.qrInvalid;
    }
    return null;
  }

  List<Map<String, Object>> _payments(
    SalePayment payment,
    int? cash,
    int total,
  ) {
    if (total == 0) return [];
    final (cashTotal, bankTotal) = switch (payment) {
      SalePayment.cash => (total, 0),
      SalePayment.bank || SalePayment.vietQr => (0, total),
      SalePayment.split => (cash!, total - cash),
    };
    return [
      if (cashTotal > 0)
        {'method': 'CASH', 'amount': ShiftCash.toJson(cashTotal)},
      if (bankTotal > 0)
        {'method': 'BANK', 'amount': ShiftCash.toJson(bankTotal)},
    ];
  }

  Future<SaleReceipt?> _send(SaleAttempt attempt, {required bool saved}) async {
    try {
      if (!saved) await _sales.save(_accountId!, attempt);
      pending.value = attempt;
      if (!canAct) return null;
      if (attempt.useQr) {
        if (attempt.qr != null) return null;
        final qr = await _sales.createQr(attempt);
        final waiting = attempt.withQr(qr);
        await _sales.save(_accountId!, waiting);
        pending.value = waiting;
        return null;
      }
      final receipt = await _sales.checkout(attempt);
      return await _finish(attempt, receipt);
    } catch (failure) {
      await _handleCheckoutFailure(failure);
      return null;
    }
  }

  Future<SaleReceipt> _finish(SaleAttempt attempt, SaleReceipt receipt) async {
    await _sales.clear(_accountId!);
    paid = attempt.payments;
    cart.clear();
    pending.value = null;
    return receipt;
  }

  Future<SaleReceipt?> checkQr({bool cancel = false}) async {
    final attempt = pending.value;
    final qr = attempt?.qr;
    if (attempt == null || qr == null || !canAct || isLoadingOverlay.value) {
      return null;
    }
    isLoadingOverlay.value = true;
    checkoutError.value = null;
    try {
      final status = await _checkQrStatus(qr.data.id, attempt.key, cancel);
      if (!canAct || pending.value?.key != attempt.key) return null;
      if (status == 'COMPLETED') {
        return await _finish(
          attempt,
          SaleReceipt(qr.data.id, qr.data.code, qr.total),
        );
      }
      if (status == 'CANCELLED') {
        await _sales.clear(_accountId!);
        pending.value = null;
        checkoutError.value = SalesStrings.qrCancelled;
      }
    } catch (failure) {
      checkoutError.value = message(failure, SalesStrings.qrFailed);
    } finally {
      isLoadingOverlay.value = false;
    }
    return null;
  }

  Future<String> _checkQrStatus(String id, String key, bool cancel) async {
    if (!cancel) return _sales.qrStatus(id);
    try {
      return await _sales.qrStatus(id, cancel: true);
    } catch (_) {
      if (!canAct || pending.value?.key != key) rethrow;
      final status = await _sales.qrStatus(id);
      if (status == 'PENDING_PAYMENT') rethrow;
      return status;
    }
  }

  Future<void> _handleCheckoutFailure(Object failure) async {
    final status = failure is DioException
        ? failure.response?.statusCode
        : null;
    final hadPending = pending.value != null;
    if (status == 503 &&
        pending.value?.useQr == true &&
        failure is DioException &&
        failure.response?.data is Map) {
      checkoutError.value = SalesStrings.qrUnavailable;
      await _clearRejected();
      return;
    }
    if (hadPending && const {400, 403, 404, 409, 422}.contains(status)) {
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
      : error is DioException && error.response == null
      ? SalesStrings.timeout
      : fallback;
}
