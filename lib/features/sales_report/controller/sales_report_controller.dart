import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/sales_report_strings.dart';
import 'package:mini_mart_flutter/features/invoice/invoice_pdf.dart';
import '../model/report_period.dart';
import '../model/sales_report.dart';
import '../repository/sales_report_repository.dart';

enum ReportTab { business, product, inventory }

enum StockScope { active, inactive, all }

class SalesReportController extends BaseGetxController {
  SalesReportController(this._repository);
  final SalesReportRepository _repository;

  final tab = ReportTab.business.obs;
  final filter = reportWindow(ReportGroup.day, vietnamToday()).obs;
  final points = <ReportPoint>[].obs;
  final selected = 0.obs;
  final error = RxnString();
  DateTime anchor = vietnamToday();

  final productDate = vietnamToday().obs;
  final beforeDiscount = false.obs;
  final products = Rxn<List<BestSeller>>();
  final productLoading = false.obs;
  final productError = RxnString();

  final stock = Rxn<StockValue>();
  final scope = StockScope.active.obs;
  final stockLoading = false.obs;
  final stockError = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  ReportPoint? get point => points.isEmpty
      ? null
      : points[selected.value.clamp(0, points.length - 1)];

  Future<void> load() async {
    if (isShowLoading.value) return;
    isShowLoading.value = true;
    error.value = null;
    points.clear();
    try {
      points.assignAll(await _fetchPoints());
      selected.value = points.isEmpty ? 0 : points.length - 1;
    } on BaseErrorResponse catch (e) {
      error.value = e.message ?? ReportStrings.error;
    } on Exception {
      error.value = ReportStrings.error;
    } finally {
      isShowLoading.value = false;
    }
  }

  Future<List<ReportPoint>> _fetchPoints() async {
    final current = filter.value;
    final report = await _repository.load(current);
    if (current.group == ReportGroup.day) return dayPoints(report, anchor);
    if (current.group == ReportGroup.month) return monthPoints(report, anchor);
    return shiftPoints(report, await _repository.shifts());
  }

  Future<void> selectGroup(ReportGroup group) async {
    if (isShowLoading.value || group == filter.value.group) return;
    filter.value = reportWindow(group, anchor);
    await load();
  }

  Future<void> pickAnchor(DateTime date) async {
    if (isShowLoading.value) return;
    anchor = date;
    filter.value = reportWindow(filter.value.group, date);
    await load();
  }

  bool get tabLoading => switch (tab.value) {
    ReportTab.business => isShowLoading.value,
    ReportTab.product => productLoading.value,
    ReportTab.inventory => stockLoading.value,
  };

  bool _businessStale = false;

  Future<void> refreshTab() {
    _businessStale = tab.value != ReportTab.business;
    if (tab.value != ReportTab.product) products.value = null;
    if (tab.value != ReportTab.inventory) stock.value = null;
    return switch (tab.value) {
      ReportTab.business => load(),
      ReportTab.product => loadProducts(),
      ReportTab.inventory => loadStock(),
    };
  }

  Future<void> selectTab(ReportTab next) async {
    tab.value = next;
    if (next == ReportTab.business && _businessStale) {
      _businessStale = false;
      return load();
    }
    if (next == ReportTab.product && products.value == null) {
      return loadProducts();
    }
    if (next == ReportTab.inventory && stock.value == null) return loadStock();
  }

  Future<void> pickProductDate(DateTime date) async {
    if (productLoading.value) return;
    productDate.value = date;
    await loadProducts();
  }

  Future<void> loadProducts() async {
    if (productLoading.value) return;
    productLoading.value = true;
    productError.value = null;
    products.value = null;
    final date = productDate.value;
    try {
      products.value = await _repository.top((
        from: date,
        to: date,
        group: ReportGroup.day,
        shiftId: '',
      ), false);
    } catch (_) {
      productError.value = ReportStrings.error;
    } finally {
      productLoading.value = false;
    }
  }

  /// Three best sellers by the chosen side of the discount.
  List<BestSeller> get topProducts {
    int metric(BestSeller item) =>
        beforeDiscount.value ? item.grossRevenue ?? item.revenue : item.revenue;
    final items = [...?products.value]
      ..sort((a, b) => metric(b).compareTo(metric(a)));
    return items.take(3).toList();
  }

  Future<void> loadStock() async {
    if (stockLoading.value) return;
    stockLoading.value = true;
    stockError.value = null;
    stock.value = null;
    try {
      final active = await _repository.valuation();
      final all = await _repository.valuation(includeInactive: true);
      stock.value = (active: active, all: all, at: vietnamNow());
    } catch (_) {
      stockError.value = ReportStrings.stockError;
    } finally {
      stockLoading.value = false;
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
}
