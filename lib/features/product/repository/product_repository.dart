import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';

class ProductRepository {
  const ProductRepository(this._dio);

  final Dio _dio;

  Future<List<Product>> activeProducts() => _products(false);

  Future<List<Product>> inactiveProducts() => _products(true);

  Future<List<Product>> _products(bool inactive) async {
    final products = <Product>[];
    for (var page = 1; ; page++) {
      final uri = _uri(StringValue.apiProductsPath).replace(
        queryParameters: {
          if (inactive) 'is_active': 'false',
          'page': page.toString(),
          'pageSize': '100',
        },
      );
      final response = await _dio.getUri<Object?>(uri);
      if (response.data case final List<Object?> rows when page == 1) {
        return rows.map(Product.fromJson).toList(growable: false);
      }
      if (response.data case {
        'rows': final List<Object?> rows,
        'page': final int current,
        'hasMore': final bool more,
      } when current == page && (!more || rows.isNotEmpty)) {
        products.addAll(rows.map(Product.fromJson));
        if (!more) return products;
        continue;
      }
      throw const FormatException();
    }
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
