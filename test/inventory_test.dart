import 'package:flutter_test/flutter_test.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';

void main() {
  test('Batch labels distinguish expiry from missing dates', () {
    final batch = {
      'id': 1,
      'batchCode': 'B-01',
      'productName': 'Milk',
      'baseUnit': 'box',
      'remainingQty': 3,
      'initialQty': 10,
      'importPrice': '6000.00',
    };
    expect(stockRow(StockTab.batches, batch).status, StockStrings.noExpiry);
    final row = stockRow(StockTab.batches, {
      ...batch,
      'expiryDate': '2022-09-08T00:00:00Z',
    });
    expect(row.status, StockStrings.expired);
    expect(
      adjustmentError(row, 'STOCKTAKE_ADJUST', 2),
      StockStrings.expiredNoAddHint,
    );
    expect(adjustmentError(row, 'EXPIRED_WRITEOFF', -2), isNull);
    final blocked = stockRow(StockTab.batches, {...batch, 'status': 'EXPIRED'});
    expect(
      adjustmentError(blocked, 'STOCKTAKE_ADJUST', 1),
      StockStrings.expiredNoAddHint,
    );
    expect(row.expiry, '08/09/2022');
    expect(row.caption, 'B-01');
    expect(row.fields.map((f) => f.value), ['10 box', '3 box', '6.000 đ', '—']);
  });
  test('Low stock compares quantities in the same base unit', () {
    final row = stockRow(StockTab.low, {
      'name': 'Water',
      'sku': 'NUOC500',
      'available_base_qty': 6,
      'min_stock_threshold': 10,
      'base_unit': 'chai',
    });
    expect(row.caption, 'NUOC500');
    expect(row.fields.map((f) => f.value), ['6 chai', '10 chai']);
  });
  test('Movement shows signed increase, local time and blank placeholders', () {
    final row = stockRow(StockTab.movements, {
      'productName': 'Water',
      'type': 'IMPORT',
      'beforeQty': 0,
      'afterQty': 12,
      'qtyChange': 12,
      'createdAt': '2026-12-20T20:30:00Z',
      'note': '  ',
    });
    expect(row.fields.map((f) => f.value), [
      '0',
      '+12',
      '12',
      '—',
      '03:30 21/12/2026',
      '—',
    ]);
    expect(
      row.fields.singleWhere((f) => f.label == StockStrings.change).change,
      12,
    );
  });
  test('Validate inventory deltas before sending', () {
    expect(validAdjustment(2, 'DAMAGED', -2), isTrue);
    expect(validAdjustment(2, 'DAMAGED', 1), isFalse);
    expect(validAdjustment(2, 'EXPIRED_WRITEOFF', -3), isFalse);
    expect(validAdjustment(2, 'STOCKTAKE_ADJUST', 0), isFalse);
    expect(validAdjustment(2, 'STOCKTAKE_ADJUST', 3), isTrue);
    expect(validAdjustment(2147483647, 'STOCKTAKE_ADJUST', 1), isFalse);
  });
}
