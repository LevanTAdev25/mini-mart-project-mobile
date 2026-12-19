import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ProductScannerPage extends StatefulWidget {
  const ProductScannerPage({super.key});

  static const _formats = {
    BarcodeFormat.ean13,
    BarcodeFormat.ean8,
    BarcodeFormat.upcA,
    BarcodeFormat.upcE,
    BarcodeFormat.code128,
    BarcodeFormat.code39,
    BarcodeFormat.code93,
    BarcodeFormat.itf14,
    BarcodeFormat.itf2of5,
    BarcodeFormat.itf2of5WithChecksum,
    BarcodeFormat.codabar,
  };

  static String? productCode(Iterable<Barcode> barcodes) {
    for (final barcode in barcodes) {
      if (!_formats.contains(barcode.format)) continue;
      final value = barcode.rawValue?.trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  static bool get supported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  State<ProductScannerPage> createState() => _ProductScannerPageState();
}

class _ProductScannerPageState extends State<ProductScannerPage> {
  bool _closed = false;
  bool _warned = false;

  @override
  Widget build(BuildContext context) => ProductLayout(
    title: ProductStrings.scan,
    footer: _warned
        ? const Padding(
            padding: BaseSpacing.employeeAccountBody,
            child: Text(
              ProductStrings.invalidBarcode,
              textAlign: TextAlign.center,
            ),
          )
        : null,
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
    final value = ProductScannerPage.productCode(capture.barcodes);
    if (value == null) {
      if (_warned || capture.barcodes.isEmpty) return;
      setState(() => _warned = true);
      return;
    }
    _closed = true;
    Navigator.of(context).pop(value);
  }
}
