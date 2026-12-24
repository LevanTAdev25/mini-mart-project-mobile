import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/features/product/repository/product_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/view/product_scanner_page.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

void main() {
  _paginationTest();
  group('Restore candidates', _conflictTests);
  const qr = Barcode(format: BarcodeFormat.qrCode, rawValue: '8931234567890');
  const empty = Barcode(format: BarcodeFormat.code128, rawValue: ' ');
  const product = Barcode(
    format: BarcodeFormat.ean13,
    rawValue: ' 0012345678905 ',
  );

  test('Rejects numeric QR, matrix codes, unknown and blank barcodes', () {
    expect(
      ProductScannerPage.productCode(const [
        qr,
        empty,
        Barcode(format: BarcodeFormat.dataMatrix, rawValue: '123'),
        Barcode(format: BarcodeFormat.pdf417, rawValue: '123'),
        Barcode(format: BarcodeFormat.aztec, rawValue: '123'),
        Barcode(format: BarcodeFormat.unknown, rawValue: '123'),
      ]),
      isNull,
    );
  });

  test('Selects the first product code and preserves leading zeros', () {
    expect(
      ProductScannerPage.productCode(const [qr, empty, product]),
      '0012345678905',
    );
  });
}

void _conflictTests() {
  const first = Product(
    id: 1,
    sku: 'CAM',
    name: 'Cam',
    baseUnit: 'chai',
    units: [],
  );
  const second = Product(
    id: 2,
    sku: 'TRA',
    name: 'Trà',
    baseUnit: 'chai',
    units: [
      ProductUnit(
        id: 5,
        name: 'chai',
        rate: 1,
        price: '10000',
        barcode: '00123',
      ),
    ],
  );
  const items = [first, second];
  test('Matches by SKU or exact barcode, preserving leading zeros', () {
    expect(ProductController.uniqueConflict(items, 'CAM', {}), first);
    expect(ProductController.uniqueConflict(items, 'NEW', {'00123'}), second);
    expect(ProductController.uniqueConflict(items, 'NEW', {'123'}), isNull);
    expect(ProductController.uniqueConflict(items, 'TRA', {'00123'}), second);
  });
  test('Rejects conflicting SKU and barcode on different products', () {
    expect(ProductController.uniqueConflict(items, 'CAM', {'00123'}), isNull);
  });
}

void _paginationTest() {
  test('Loads every product page with the same filter', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    final pages = <int>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          final query = request.uri.queryParameters;
          expect(query['is_active'], 'false');
          final page = int.parse(query['page']!);
          pages.add(page);
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'page': page,
                'pageSize': 1,
                'hasMore': page == 1,
                'rows': [
                  {
                    'id': page,
                    'sku': 'S$page',
                    'name': 'Item',
                    'base_unit': 'box',
                    'units': [],
                  },
                ],
              },
            ),
          );
        },
      ),
    );
    final products = await ProductRepository(dio).inactiveProducts();
    expect(products.map((p) => p.id), [1, 2]);
    expect(pages, [1, 2]);
  });
}
