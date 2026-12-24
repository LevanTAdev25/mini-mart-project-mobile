import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/features/inventory/controller/inventory_controller.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/inventory/repository/inventory_repository.dart';
import 'package:mini_mart_flutter/features/inventory/view/manager_batch_pages.dart';
import 'package:mini_mart_flutter/features/inventory/view/manager_inventory_view.dart';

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

  test('Batches query sends productId when filtering by product', () async {
    RequestOptions? captured;
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          captured = options;
          handler.resolve(
            Response<Object?>(
              requestOptions: options,
              statusCode: 200,
              data: {'rows': [], 'hasMore': false},
            ),
          );
        },
      ),
    );
    await InventoryRepository(dio).load(StockTab.batches, 1, 0, productId: 42);
    expect(captured?.queryParameters['productId'], 42);
  });

  testWidgets('Batch hero card uses solid burgundy instead of gradient', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: BatchHero(
          caption: 'LO-001',
          quantity: '0 chai',
          name: 'Sữa rửa mặt Amisilk',
        ),
      ),
    );
    final hero = tester
        .widgetList<Container>(find.byType(Container))
        .firstWhere((container) {
          final decoration = container.decoration;
          return decoration is BoxDecoration &&
              decoration.color == BaseColor.tetBurgundy;
        });
    final decoration = hero.decoration! as BoxDecoration;
    expect(decoration.color, BaseColor.tetBurgundy);
    expect(decoration.gradient, isNull);
    expect(find.text('LO-001'), findsOneWidget);
  });

  testWidgets('Low stock screen opens with a plain count heading', (
    tester,
  ) async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(
          Response<Object?>(
            requestOptions: options,
            statusCode: 200,
            data: [
              {
                'id': 9,
                'name': 'Nước suối 500ml',
                'sku': 'NUOC500',
                'available_base_qty': 2,
                'min_stock_threshold': 10,
                'base_unit': 'chai',
              },
            ],
          ),
        ),
      ),
    );
    final controller = InventoryController(
      InventoryRepository(dio),
      initialTab: StockTab.low,
    );
    controller.onInit();
    await tester.pumpWidget(
      MaterialApp(
        home: SharedInventoryView(
          controller: controller,
          onBack: () {},
          onImport: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(StockStrings.lowStockCount(1)), findsOneWidget);
  });
}
