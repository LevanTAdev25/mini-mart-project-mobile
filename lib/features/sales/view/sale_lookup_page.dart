import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/view/product_scanner_page.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mini_mart_flutter/features/sales/controller/sales_controller.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';

class SaleLookupPage extends StatefulWidget {
  const SaleLookupPage({
    super.key,
    required this.sales,
    this.scanOnOpen = false,
  });

  final SalesController sales;
  final bool scanOnOpen;

  @override
  State<SaleLookupPage> createState() => _SaleLookupPageState();
}

class _SaleLookupPageState extends State<SaleLookupPage> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  Product? _match;
  String? _error;
  bool _notFound = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (!widget.scanOnOpen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scan();
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProductLayout(
    title: SalesStrings.barcodeTitle,
    footer: _footer(),
    body: ListView(
      padding: BaseSpacing.employeeAccountBody,
      children: [
        const ProductHeading(
          eyebrow: SalesStrings.barcodeEyebrow,
          title: SalesStrings.barcodeTitle,
          subtitle: SalesStrings.barcodeHint,
        ),
        const SizedBox(height: BaseSpacing.space12),
        _barcodeField(),
        const SizedBox(height: BaseSpacing.space12),
        if (_loading) Center(child: BaseWidget.buildLoading()),
        if (_match case final product?) _matchPanel(product),
        if (_error case final error?) _errorPanel(error),
      ],
    ),
  );

  Widget _barcodeField() => TextField(
    controller: _input,
    focusNode: _focus,
    readOnly: _loading,
    onChanged: (_) => setState(_clearResult),
    onSubmitted: (_) => _lookup(),
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      labelText: SalesStrings.barcode,
      suffixIcon: IconButton(
        tooltip: SalesStrings.scan,
        onPressed: _loading ? null : _scan,
        icon: const Icon(Icons.qr_code_scanner),
      ),
    ),
  );

  Widget _matchPanel(Product product) {
    final unit = product.units.single;
    return Column(
      spacing: BaseSpacing.space10,
      children: [
        ProductPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: BaseSpacing.space6,
            children: [
              const Chip(
                label: Text(SalesStrings.found),
                backgroundColor: BaseColor.lime,
              ),
              ProductSection(title: product.name),
              Text('${product.sku} · ${SalesStrings.unit} ${unit.name}'),
              const Divider(),
              ProductSection(
                title: SalesStrings.price,
                trailing: salePrice(unit.price),
              ),
            ],
          ),
        ),
        _link(SalesStrings.anotherBarcode, SalesStrings.barcodeHint, _reset),
      ],
    );
  }

  Widget _errorPanel(String error) => Column(
    spacing: BaseSpacing.space10,
    children: [
      ProductPanel(
        color: BaseColor.pink,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_notFound) const ProductSection(title: SalesStrings.notFound),
            Text(error),
          ],
        ),
      ),
      _link(
        SalesStrings.searchByName,
        SalesStrings.returnToSales,
        () => Navigator.of(context).pop(),
      ),
    ],
  );

  Widget _link(String title, String subtitle, VoidCallback onTap) => Card(
    margin: EdgeInsets.zero,
    color: BaseColor.surface,
    child: ListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right, color: BaseColor.primary),
      onTap: onTap,
    ),
  );

  Widget _footer() {
    final unit = _match?.units.single;
    if (unit != null) {
      return SaleFooter(
        label: '${SalesStrings.addOne} ${unit.name} ${SalesStrings.intoCart}',
        onPressed: _add,
      );
    }
    if (_notFound) {
      return SaleFooter(label: SalesStrings.tryAnother, onPressed: _reset);
    }
    return SaleFooter(
      label: SalesStrings.barcodeTitle,
      onPressed: _input.text.trim().isEmpty ? null : _lookup,
      loading: _loading,
    );
  }

  Future<void> _lookup({bool addToCart = false}) async {
    final code = _input.text.trim();
    if (code.isEmpty || _loading || !widget.sales.canAct) return;
    _focus.unfocus();
    setState(() {
      _clearResult();
      _loading = true;
    });
    try {
      final product = await widget.sales.lookup(code);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (addToCart) {
        _addProduct(product);
        return;
      }
      setState(() => _match = product);
    } catch (failure) {
      if (mounted) {
        setState(() {
          _notFound =
              failure is DioException && failure.response?.statusCode == 404;
          _error = _notFound
              ? SalesStrings.notFoundHint
              : SalesController.message(failure, SalesStrings.lookupError);
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _clearResult() {
    _error = null;
    _notFound = false;
    _match = null;
  }

  void _reset() {
    _input.clear();
    setState(_clearResult);
    _focus.requestFocus();
  }

  Future<void> _scan() async {
    if (_loading || ModalRoute.of(context)?.isCurrent != true) return;
    if (!ProductScannerPage.supported) {
      showProductMessage(context, SalesStrings.cameraUnavailable);
      return;
    }
    _focus.unfocus();
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ProductScannerPage()),
    );
    if (!mounted || code == null) return;
    _input.text = code;
    await _lookup(addToCart: true);
  }

  void _add() {
    final product = _match;
    if (product == null) return;
    _addProduct(product);
  }

  void _addProduct(Product product) {
    final error = widget.sales.add(product, product.units.single);
    if (error != null) {
      if (_match == null) {
        setState(() => _error = error);
        return;
      }
      showProductMessage(context, error);
      return;
    }
    Navigator.of(context).pop(product);
  }
}
