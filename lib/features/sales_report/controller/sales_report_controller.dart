import 'package:mini_mart_flutter/features/invoice/invoice_pdf.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/sales_report_strings.dart';
import '../model/sales_report.dart';
import '../repository/sales_report_repository.dart';

class SalesReportController extends BaseGetxController {
  SalesReportController(this._repository);
  final SalesReportRepository _repository;
  final filter = currentMonth(DateTime.now()).obs;
  final report = Rxn<SalesReport>();
  final error = RxnString();
  final from = Rxn<DateTime>();
  final to = Rxn<DateTime>();
  final group = ReportGroup.day.obs;
  final shift = TextEditingController();
  final validation = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    if (isShowLoading.value) return;
    isShowLoading.value = true;
    error.value = null;
    report.value = null;
    try {
      report.value = await _repository.load(filter.value);
    } on BaseErrorResponse catch (e) {
      error.value = e.message ?? ReportStrings.error;
    } on Exception {
      error.value = ReportStrings.error;
    } finally {
      isShowLoading.value = false;
    }
  }

  final best = <BestSeller>[].obs;
  final inventory = RxnInt();
  final byQuantity = false.obs;
  final includeInactive = false.obs;
  final statsError = RxnString();

  Future<void> statistics({bool quantity = false}) async {
    if (isLoadingOverlay.value) return;
    isLoadingOverlay.value = true;
    byQuantity.value = quantity;
    statsError.value = null;
    best.clear();
    inventory.value = null;
    try {
      inventory.value = await _repository.valuation(
        includeInactive: includeInactive.value,
      );
      if (filter.value.shiftId.isEmpty) {
        best.assignAll(await _repository.top(filter.value, quantity));
      }
    } catch (_) {
      statsError.value = ReportStrings.error;
    } finally {
      isLoadingOverlay.value = false;
    }
  }

  Future<String?> export() async {
    if (isLoadingOverlay.value) return null;
    isLoadingOverlay.value = true;
    try {
      final bytes = await _repository.export(filter.value);
      final saved = await InvoicePdf.channel.invokeMethod<bool>('saveExcel', {
        'name': 'sales-report.xlsx',
        'bytes': bytes,
      });
      return saved == true ? ReportStrings.exported : null;
    } catch (_) {
      return ReportStrings.error;
    } finally {
      isLoadingOverlay.value = false;
    }
  }

  void edit() {
    final current = filter.value;
    from.value = current.from;
    to.value = current.to;
    group.value = current.group;
    shift.text = current.shiftId;
    validation.value = null;
  }

  bool apply() {
    final ReportFilter next = (
      from: from.value,
      to: to.value,
      group: group.value,
      shiftId: shift.text.trim(),
    );
    validation.value = next.validationError;
    if (validation.value != null || isShowLoading.value) return false;
    filter.value = next;
    load();
    return true;
  }

  @override
  void onClose() {
    shift.dispose();
    super.onClose();
  }
}
