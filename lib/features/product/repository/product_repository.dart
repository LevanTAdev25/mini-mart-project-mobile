import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';

class ProductRepository {
  const ProductRepository(this._dio);

  final Dio _dio;

  Future<List<Product>> activeProducts() => _all(false);

  Future<List<Product>> inactiveProducts() => _all(true);

  Future<List<Product>> _all(bool inactive) async {
    final products = <int, Product>{};
    for (var page = 1; ; page++) {
      final result = await list(inactive: inactive, page: page);
      final previous = products.length;
      for (final item in result.rows) {
        products[item.id] = item;
      }
      if (!result.more) return products.values.toList();
      if (products.length == previous) throw const FormatException();
    }
  }

  Future<({List<Product> rows, bool more})> list({
    required bool inactive,
    required int page,
    String search = '',
  }) async {
    final response = await _dio.get<Object?>(
      StringValue.apiProductsPath,
      queryParameters: {
        'is_active': !inactive,
        'page': page,
        'pageSize': 20,
        if (search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    if (response.data case {
      'rows': final List<Object?> rows,
      'page': final int current,
      'pageSize': final int size,
      'hasMore': final bool more,
    } when current == page && size > 0 && (!more || rows.isNotEmpty)) {
      return (rows: rows.map(Product.fromJson).toList(), more: more);
    }
    throw const FormatException();
  }

  Future<Product> findBarcode(String barcode) async {
    final path =
        '${StringValue.apiProductBarcodePath}/${Uri.encodeComponent(barcode)}';
    final response = await _dio.getUri<Object?>(_uri(path));
    if (response.data case {'unit': final Object unit}) {
      return Product.fromJson(
        response.data,
        units: [ProductUnit.fromJson(unit)],
      );
    }
    throw const FormatException();
  }

  Future<Product> create(Map<String, Object> input) async {
    final response = await _dio.postUri<Object?>(
      _uri(StringValue.apiProductsPath),
      data: input,
    );
    return Product.fromJson(response.data);
  }

  Future<Product> update(Product product, Map<String, Object> input) async {
    final response = await _dio.patchUri<Object?>(
      _uri(_productPath(product.id)),
      data: input,
    );
    if (input['is_active'] == true && !_isRestored(response.data, product.id)) {
      throw const FormatException();
    }
    final data = response.data as Map<String, dynamic>;
    return Product.fromJson({
      'min_stock_threshold': input['min_stock_threshold'] ?? product.threshold,
      ...data,
    }, units: product.units);
  }

  bool _isRestored(Object? data, int id) =>
      data is Map && data['id'] == id && data['is_active'] == true;

  Future<ProductUnit> addUnit(int id, Map<String, Object?> input) async {
    final path = '${_productPath(id)}/${StringValue.apiProductUnitsSegment}';
    final response = await _dio.postUri<Object?>(_uri(path), data: input);
    return ProductUnit.fromJson(response.data);
  }

  Future<ProductUnit> updateUnit(
    int productId,
    int unitId,
    Map<String, Object?> input,
  ) async {
    final path =
        '${_productPath(productId)}/${StringValue.apiProductUnitsSegment}/$unitId';
    final response = await _dio.patchUri<Object?>(_uri(path), data: input);
    return ProductUnit.fromJson(response.data);
  }

  Future<int> importBatch(Map<String, Object> input) async {
    final response = await _dio.postUri<Object?>(
      _uri(StringValue.apiInventoryImportPath),
      data: input,
    );
    if (response.data case {'batchId': final int id}) return id;
    throw const FormatException();
  }

  String _productPath(int id) => '${StringValue.apiProductsPath}/$id';
  Uri _uri(String path) => Uri.parse(_dio.options.baseUrl).resolve(path);
}
