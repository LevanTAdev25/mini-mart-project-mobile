import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';

enum StockTab {
  batches(StockStrings.batches, '/api/inventory/batches'),
  low(StockStrings.low, '/api/inventory/low-stock'),
  movements(StockStrings.moves, '/api/inventory/movements');

  const StockTab(this.label, this.path);
  final String label, path;
}

typedef StockRow = ({
  String title,
  List<StockField> fields,
  String unit,
  int? id,
  int qty,
  String caption,
  String status,
  String? kind,
  String? expiry,
});
typedef StockField = ({String label, String value, int change});
typedef StockPage = ({List<StockRow> rows, bool more});
const adjustments = ['STOCKTAKE_ADJUST', 'DAMAGED', 'EXPIRED_WRITEOFF'];

bool validAdjustment(int current, String kind, int? change) {
  if (change == null || change == 0 || !adjustments.contains(kind)) {
    return false;
  }
  if (change > 0 && kind != 'STOCKTAKE_ADJUST') return false;
  return change >= -current && change <= 2147483647 - current;
}

StockRow stockRow(StockTab tab, Map<String, dynamic> m) => switch (tab) {
  StockTab.batches => _batch(m),
  StockTab.low => _low(m),
  StockTab.movements => _movement(m),
};

String _text(Object? value) =>
    ProductInput.optionalText(value?.toString() ?? '') ??
    ProductStrings.emptyValue;
StockField _field(String label, Object? value, {int change = 0}) =>
    (label: label, value: _text(value), change: change);

String _quantity(Object? n, String unit) =>
    n == null ? ProductStrings.emptyValue : '$n $unit'.trim();

String _price(Object? amount) {
  final value = amount?.toString().trim();
  if (value == null || num.tryParse(value)?.isFinite != true) {
    return ProductStrings.emptyValue;
  }
  return '${ProductInput.displayMoney(value)} ${ProductStrings.currency}';
}

String? _date(Object? raw) {
  final date = DateTime.tryParse(raw?.toString() ?? '');
  return date == null ? null : ProductInput.displayDate(date);
}

String? _time(Object? raw) {
  final date = DateTime.tryParse(raw?.toString() ?? '');
  if (date == null) return null;
  final local = date.toUtc().add(const Duration(hours: 7));
  return '${local.toIso8601String().substring(11, 16)} ${ProductInput.displayDate(local)}';
}

StockRow _batch(Map<String, dynamic> m) {
  final unit = m['baseUnit'] as String? ?? '';
  final n = m['remainingQty'] as int;
  final expiry = DateTime.tryParse(m['expiryDate'] as String? ?? '');
  return (
    title: m['productName'] as String,
    caption: _text(m['batchCode']),
    kind: null,
    expiry: expiry == null ? null : ProductInput.displayDate(expiry),
    status: _status(m['status'], expiry),
    id: m['id'] as int,
    qty: n,
    unit: unit,
    fields: [
      _field(StockStrings.initial, _quantity(m['initialQty'], unit)),
      _field(StockStrings.remaining, _quantity(n, unit)),
      _field(StockStrings.price, _price(m['importPrice'])),
      _field(StockStrings.manufactured, _date(m['manufacturingDate'])),
    ],
  );
}

StockRow _low(Map<String, dynamic> m) {
  final n = m['available_base_qty'] as int;
  final unit = m['base_unit'] as String? ?? '';
  return (
    title: m['name'] as String,
    caption: _text(m['sku']),
    kind: null,
    expiry: null,
    status: n == 0 ? StockStrings.none : StockStrings.lowStatus,
    id: null,
    qty: n,
    unit: unit,
    fields: [
      _field(StockStrings.current, _quantity(n, unit)),
      _field(StockStrings.limit, _quantity(m['min_stock_threshold'], unit)),
    ],
  );
}

StockRow _movement(Map<String, dynamic> m) {
  final kind = m['type'] as String;
  final delta = m['qtyChange'] as int?;
  return (
    title: m['productName'] as String,
    caption: _text(m['batchCode']),
    kind: kind,
    expiry: null,
    status: StockStrings.types[kind] ?? kind,
    id: null,
    qty: m['afterQty'] as int,
    unit: '',
    fields: [
      _field(StockStrings.before, m['beforeQty']),
      _field(
        StockStrings.change,
        delta != null && delta > 0 ? '+$delta' : delta,
        change: delta ?? 0,
      ),
      _field(StockStrings.after, m['afterQty']),
      _field(StockStrings.actor, m['createdByUsername']),
      _field(StockStrings.time, _time(m['createdAt'])),
      _field(StockStrings.note, m['note']),
    ],
  );
}

String _status(Object? state, DateTime? expiry) {
  if (state == 'EXPIRED') return StockStrings.expired;
  if (expiry == null) return StockStrings.noExpiry;
  final now = DateTime.now().toUtc().add(const Duration(hours: 7));
  final days = DateTime.utc(
    expiry.year,
    expiry.month,
    expiry.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  if (days < 0) return StockStrings.expired;
  return days <= 30 ? StockStrings.due : StockStrings.available;
}
