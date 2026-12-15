import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ProductScannerPage extends StatefulWidget {
  const ProductScannerPage({super.key});

  static bool get supported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  State<ProductScannerPage> createState() => _ProductScannerPageState();
}

class _ProductScannerPageState extends State<ProductScannerPage> {
  bool _closed = false;

  @override
  Widget build(BuildContext context) => ProductLayout(
    title: ProductStrings.scan,
    body: MobileScanner(
      onDetect: _detect,
      errorBuilder: (_, _) => const Center(
        child: Padding(
          padding: BaseSpacing.employeeAccountBody,
          child: Text(ProductStrings.scanError, textAlign: TextAlign.center),
        ),
      ),
    ),
  );

  void _detect(BarcodeCapture capture) {
    if (!mounted || _closed || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value == null || value.isEmpty) continue;
      _closed = true;
      Navigator.of(context).pop(value);
      return;
    }
  }
}
