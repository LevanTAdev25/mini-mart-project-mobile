import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/features/invoice/invoice_pdf.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/invoice/repository/invoice_repository.dart';

class InvoiceController extends BaseGetxController {
  InvoiceController(this.repository, {this.orderId, this.canRefund = false});
  final InvoiceRepository repository;
  final String? orderId;
  final bool canRefund;
  bool get refundable => canRefund && detail.value?.status == 'COMPLETED';

  Future<String?> refund(Invoice order) async {
    if (!refundable || isLoadingOverlay.value || detail.value != order) {
      return null;
    }
    isLoadingOverlay.value = true;
    var result = InvoiceStrings.refunded;
    try {
      await repository.refund(order.id);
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
      final dates = range.value;
      final result = await repository.history(
        _page + 1,
        from: dates?.start,
        to: dates?.end,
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
