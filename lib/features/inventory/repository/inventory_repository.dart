import 'package:dio/dio.dart';
import '../model/stock.dart';

class InventoryRepository {
  const InventoryRepository(this._dio);
  final Dio _dio;
  static const _adjust = '/api/inventory/adjust';

  Future<StockPage> load(
    StockTab tab,
    int page,
    int filter, {
    int? productId,
    int? batchId,
    int? pageSize,
  }) async {
    final result = await _dio.get<Object?>(
      tab.path,
      queryParameters: {
        if (tab != StockTab.low) 'page': page,
        if (tab != StockTab.low && pageSize != null) 'pageSize': pageSize,
        if (tab == StockTab.movements && batchId != null) 'batchId': batchId,
        if (tab == StockTab.batches && productId != null)
          'productId': productId,
        if (tab == StockTab.batches && filter == 1) 'expiringInDays': 30,
        if (tab == StockTab.batches && filter == 3) 'status': 'ACTIVE',
        if (tab == StockTab.batches && filter == 2) 'status': 'EXPIRED',
      },
    );
    final data = result.data;
    final list = data is List && tab == StockTab.low
        ? data
        : (data as Map)['rows'] as List;
    return (
      rows: list
          .map((item) => stockRow(tab, item as Map<String, dynamic>))
          .toList(),
      more: data is Map && data['hasMore'] == true,
    );
  }

  Future<StockAdjustment> adjust(
    StockRow row,
    String kind,
    int delta,
    String note,
  ) async {
    if (row.id == null ||
        note.trim().length < 3 ||
        adjustmentError(row, kind, delta) != null) {
      throw const FormatException();
    }
    final response = await _dio.post<Object?>(
      _adjust,
      data: {
        'batchId': row.id,
        'type': kind,
        'qtyChange': delta,
        'note': note.trim(),
      },
    );
    if (response.data case {
      'batchId': final int id,
      'beforeQty': final int before,
      'afterQty': final int after,
    } when id == row.id) {
      return (before: before, after: after);
    }
    throw const FormatException();
  }
}
