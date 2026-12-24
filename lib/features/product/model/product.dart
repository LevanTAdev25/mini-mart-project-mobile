class ProductUnit {
  const ProductUnit({
    required this.id,
    required this.name,
    required this.rate,
    required this.price,
    required this.barcode,
  });

  factory ProductUnit.fromJson(Object? data) {
    if (data case {
      'id': final int id,
      'unit_name': final String name,
      'conversion_rate': final int rate,
      'price': final String price,
      'barcode': final String? barcode,
    }) {
      return ProductUnit(
        id: id,
        name: name,
        rate: rate,
        price: price,
        barcode: barcode,
      );
    }
    throw const FormatException();
  }

  final int id;
  final String name;
  final int rate;
  final String price;
  final String? barcode;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.sku,
    required this.baseUnit,
    required this.units,
    this.availableBaseQty,
    this.threshold = 0,
  });

  factory Product.fromJson(Object? data, {List<ProductUnit>? units}) {
    if (data
        case final Map<Object?, Object?> fields &&
            {
              'id': final int id,
              'name': final String name,
              'sku': final String sku,
              'base_unit': final String baseUnit,
            }) {
      final available = fields['available_base_qty'];
      return Product(
        id: id,
        name: name,
        sku: sku,
        baseUnit: baseUnit,
        threshold: fields['min_stock_threshold'] as int? ?? 0,
        units: units ?? _readUnits(data),
        availableBaseQty: available is int && available >= 0 ? available : null,
      );
    }
    throw const FormatException();
  }

  static List<ProductUnit> _readUnits(Object? data) {
    if (data case {'units': final List<Object?> units}) {
      return List.unmodifiable(units.map(ProductUnit.fromJson));
    }
    throw const FormatException();
  }

  final int id;
  final String name;
  final String sku;
  final String baseUnit;
  final List<ProductUnit> units;
  final int? availableBaseQty;
  final int threshold;

  bool get hasLowStock {
    final quantity = availableBaseQty;
    return quantity != null && quantity <= threshold;
  }

  Product withUpdatedUnit(ProductUnit updated) => Product(
    id: id,
    name: name,
    sku: sku,
    baseUnit: baseUnit,
    availableBaseQty: availableBaseQty,
    threshold: threshold,
    units: [
      for (final unit in units)
        if (unit.id == updated.id) updated else unit,
      if (!units.any((u) => u.id == updated.id)) updated,
    ],
  );
}
