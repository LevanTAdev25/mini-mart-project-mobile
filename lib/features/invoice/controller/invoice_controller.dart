import 'package:mini_mart_flutter/features/shift/repository/shift_repository.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/features/invoice/invoice_pdf.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/invoice/repository/invoice_repository.dart';

enum InvoiceFilter {
  all(null),
  currentShift(null),
  completed('COMPLETED'),
  refunded('REFUNDED'),
  cancelled('CANCELLED');

  const InvoiceFilter(this.status);
  final String? status;
}

class InvoiceController extends BaseGetxController {
  InvoiceController(
    this.repository, {
    this.orderId,
    this.canRefund = false,
    this.cashierShifts,
    this.canRefundCash = false,
  });
  final InvoiceRepository repository;
  final String? orderId;
  final bool canRefund;
  final ShiftRepository? cashierShifts;
  bool get isCashierHistory => cashierShifts != null;
  final selectedFilter = Rxn<InvoiceFilter>();
  final shiftId = RxnInt();

  Future<void> selectFilter(InvoiceFilter filter) async {
    if (selectedFilter.value == filter) return;
    selectedFilter.value = filter;
    await reload();
  }

  Future<bool> _resolveShift(int request) async {
    final shifts = cashierShifts;
    final filter = selectedFilter.value;
    if (shifts == null || _page > 0) return true;
    if (filter != null && filter != InvoiceFilter.currentShift) return true;
    final shift = await shifts.current();
    if (isClosed || request != _request) return false;
    shiftId.value = shift?.id;
    if (shift != null) {
      selectedFilter.value = InvoiceFilter.currentShift;
      return true;
    }
    if (filter == null) {
      selectedFilter.value = InvoiceFilter.all;
      return true;
    }
    error.value = StringValue.dashboardShiftClosed;
    return false;
  }

  final bool canRefundCash;
  final status = RxnString();

  Future<void> filterOrder(String? state, int? shift) {
    status.value = state;
    shiftId.value = shift;
    return reload();
  }

  bool get refundable => canRefund && detail.value?.status == 'COMPLETED';

  Future<String?> refund(
    Invoice order,
    String note, {
    bool cash = false,
  }) async {
    if (note.trim().length < 3 || (cash && !canRefundCash)) return null;
    if (!refundable || isLoadingOverlay.value || detail.value != order) {
      return null;
    }
    isLoadingOverlay.value = true;
    var result = InvoiceStrings.refunded;
    try {
      final shift = cash ? await repository.currentShiftId() : null;
      if (cash && shift == null) return InvoiceStrings.needShift;
      if (isClosed || detail.value != order) return null;
      await repository.refund(order.id, note, cashShift: shift);
    } on BaseErrorResponse catch (error) {
      result =
          error.serverMessage ?? error.message ?? InvoiceStrings.checkStatus;
    } catch (_) {
      result = InvoiceStrings.checkStatus;
    } finally {
      if (!isClosed) {
        detail.value = null;
        await reload();
        isLoadingOverlay.value = false;
      }
    }
    return result;
  }

  final rows = <Invoice>[].obs;
  final detail = Rxn<Invoice>();
  final range = Rxn<DateTimeRange>();
  final error = RxnString();
  final hasMore = false.obs;
  int _page = 0;
  int _request = 0;

  @override
  void onInit() {
    super.onInit();
    reload();
  }

  Future<void> filter(DateTimeRange? dates) {
    range.value = dates;
    return reload();
  }

  Future<void> reload() {
    _page = 0;
    rows.clear();
    hasMore.value = false;
    return _load();
  }

  Future<void> more() async {
    if (isShowLoading.value || !hasMore.value || error.value != null) return;
    await _load();
  }

  Future<void> retry() => _load();

  Future<String?> savePdf(Invoice order) async {
    if (isLoadingOverlay.value) return null;
    isLoadingOverlay.value = true;
    try {
      return await InvoicePdf.save(order) ? InvoiceStrings.saved : null;
    } catch (_) {
      return InvoiceStrings.saveError;
    } finally {
      if (!isClosed) isLoadingOverlay.value = false;
    }
  }

  Future<void> _load() async {
    final request = ++_request;
    bool current() => !isClosed && request == _request;
    isShowLoading.value = true;
    error.value = null;
    try {
      final id = orderId;
      if (id != null) {
        final result = await repository.detail(id);
        if (current()) detail.value = result;
        return;
      }
      if (!await _resolveShift(request) || !current()) return;
      final dates = range.value;
      final result = await repository.history(
        _page + 1,
        from: dates?.start,
        to: dates?.end,
        status: selectedFilter.value?.status ?? status.value,
        shiftId: isCashierHistory
            ? (selectedFilter.value == InvoiceFilter.currentShift
                  ? shiftId.value
                  : null)
            : shiftId.value,
      );
      if (!current()) return;
      _page++;
      final ids = rows.map((e) => e.id).toSet();
      rows.addAll(result.rows.where((e) => ids.add(e.id)));
      hasMore.value = result.hasMore;
    } catch (failure) {
      if (!current()) return;
      error.value = switch (failure) {
        BaseErrorResponse(statusCode: 404) => InvoiceStrings.unavailable,
        BaseErrorResponse(message: final String message) => message,
        _ => InvoiceStrings.error,
      };
    } finally {
      if (current()) isShowLoading.value = false;
    }
  }
}
