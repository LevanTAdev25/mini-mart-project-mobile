import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/dialog/base_dialog.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/view/product_scanner_page.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mini_mart_flutter/features/sales/controller/sales_controller.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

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
  bool _camera = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _camera = widget.scanOnOpen && ProductScannerPage.supported;
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_camera) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: LayoutBuilder(builder: _cameraView),
        ),
      );
    }
    return saleLayout(
      context,
      title: SalesStrings.scanTitle,
      trailing: _shiftBadge(),
      body: _body(),
    );
  }

  Widget _shiftBadge() =>
      saleChip('${SalesStrings.shift}${widget.sales.shiftId.value}', true);

  Widget _body() {
    if (_loading) return Center(child: salePanel(saleSkeleton(rows: 2)));
    if (_match case final product?) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: SingleChildScrollView(child: _actions(product)),
      );
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          spacing: 12,
          children: [
            _manual(),
            if (_error case final error?)
              Text(
                error,
                style: BaseTextStyles.body.copyWith(color: BaseColor.pos),
              ),
            _manualSearch(),
          ],
        ),
      ),
    );
  }

  TextStyle _overlayText(TextStyle style) => style.copyWith(
    color: Colors.white,
    shadows: const [Shadow(blurRadius: 5), Shadow(blurRadius: 2)],
  );

  Rect _window(Size size) {
    final width = math.min(260.0, size.width * 0.8);
    final height = math.min(width, size.height * 0.29);
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2 - 26),
      width: width,
      height: height,
    );
  }

  Widget _cameraView(BuildContext context, BoxConstraints bounds) {
    final window = _window(bounds.biggest);
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: MobileScanner(
            fit: BoxFit.cover,
            scanWindow: window,
            onDetect: _detect,
            errorBuilder: (_, _) => Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  SalesStrings.cameraUnavailable,
                  textAlign: TextAlign.center,
                  style: _overlayText(BaseTextStyles.button),
                ),
              ),
            ),
          ),
        ),
        if (_match == null && !_loading) ...[
          Positioned.fromRect(
            rect: window,
            child: IgnorePointer(child: _frame()),
          ),
          Positioned(
            top: window.bottom + 16,
            left: 20,
            right: 20,
            child: _guide(),
          ),
        ],
        _cameraControls(),
      ],
    );
  }

  Widget _cameraControls() => SafeArea(
    child: Column(
      children: [
        _cameraHeader(),
        Expanded(
          child: _loading
              ? Center(child: salePanel(saleSkeleton(rows: 2)))
              : Align(
                  alignment: Alignment.bottomCenter,
                  child: SingleChildScrollView(child: _actions(_match)),
                ),
        ),
      ],
    ),
  );

  Widget _cameraHeader() => Padding(
    padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
    child: Row(
      children: [
        const BackButton(color: Colors.white),
        Expanded(
          child: Text(
            SalesStrings.scanTitle,
            style: _overlayText(BaseTextStyles.sectionTitle),
            textAlign: TextAlign.center,
          ),
        ),
        _shiftBadge(),
      ],
    ),
  );

  Widget _frame() => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: Colors.red, width: 2),
      borderRadius: BorderRadius.circular(24),
    ),
    child: const Center(
      child: Divider(
        indent: 20,
        endIndent: 20,
        color: Colors.amber,
        thickness: 3,
      ),
    ),
  );

  Widget _actions([Product? product]) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (product != null) _result(product),
        if (product == null)
          BaseButton.action(
            role: BaseButtonRole.text,
            onPressed: () => _reset(false),
            child: Text(
              SalesStrings.barcodeHint,
              style: _overlayText(BaseTextStyles.button),
              textAlign: TextAlign.center,
            ),
          ),
        if (product != null)
          BaseButton.action(
            role: BaseButtonRole.text,
            onPressed: () => _reset(widget.scanOnOpen),
            child: Text(
              SalesStrings.anotherBarcode,
              style: _camera ? _overlayText(BaseTextStyles.button) : null,
            ),
          ),
        _manualSearch(),
      ],
    ),
  );

  void _detect(BarcodeCapture capture) {
    if (!_camera ||
        _match != null ||
        _loading ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final code = ProductScannerPage.productCode(capture.barcodes);
    if (code == null) return;
    _input.text = code;
    _lookup();
  }

  Widget _manual() => Column(
    spacing: 16,
    children: [
      TextField(
        controller: _input,
        focusNode: _focus,
        onSubmitted: (_) => _lookup(),
        decoration: InputDecoration(
          filled: false,
          labelText: SalesStrings.barcode,
          suffixIcon: BaseButton.action(
            role: widget.sales.isCashier
                ? BaseButtonRole.managerScanIcon
                : BaseButtonRole.icon,
            tooltip: SalesStrings.scan,
            onPressed: () => _reset(true),
            icon: const Icon(Icons.qr_code_scanner),
          ),
        ),
      ),
      saleAction(SalesStrings.barcodeTitle, _lookup),
    ],
  );

  Widget _result(Product p) {
    final u = p.units.single;
    final caption = _camera
        ? _overlayText(BaseTextStyles.caption)
        : BaseTextStyles.caption;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text(
          SalesStrings.found,
          style: _camera
              ? _overlayText(BaseTextStyles.caption)
              : BaseTextStyles.caption.copyWith(color: BaseColor.posGreen),
        ),
        Text(
          '${_input.text} · ${SalesStrings.stock}: ${p.availableBaseQty ?? SalesStrings.stockUnavailable} ${p.baseUnit}',
          style: caption,
        ),
        Text(
          p.name,
          style: _camera
              ? _overlayText(BaseTextStyles.sectionTitle)
              : BaseTextStyles.sectionTitle,
        ),
        Text(
          '${SalesStrings.unit}: ${u.name} (${SalesStrings.convert} ${u.rate} ${p.baseUnit}) · ${p.sku}',
          style: caption,
        ),
        Text(
          salePrice(u.price),
          style: _camera
              ? _overlayText(BaseTextStyles.metric)
              : BaseTextStyles.metric.copyWith(color: BaseColor.pos),
        ),
        saleAction(
          '${SalesStrings.addOne} ${u.name} ${SalesStrings.intoCart}',
          () => _addProduct(p),
        ),
      ],
    );
  }

  Future<void> _lookup() async {
    final code = _input.text.trim();
    if (code.isEmpty || _loading || !widget.sales.canAct) return;
    _focus.unfocus();
    final camera = _camera;
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      final product = await widget.sales.lookup(code);
      if (mounted) setState(() => _match = product);
    } catch (failure) {
      if (!mounted) return;
      if (failure is DioException && failure.response?.statusCode == 404) {
        setState(() => _loading = false);
        await _missing(code, camera);
        return;
      }
      setState(() {
        _camera = false;
        _error = SalesController.message(failure, SalesStrings.lookupError);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _missing(String code, bool camera) async {
    final again = await showDialog<bool>(
      context: context,
      builder: (dialog) => _warning(dialog, code, camera),
    );
    if (!mounted) return;
    if (again == false) {
      Navigator.pop(context);
      return;
    }
    _reset(camera);
  }

  void _reset(bool camera) {
    _input.clear();
    setState(() {
      _error = camera && !ProductScannerPage.supported
          ? SalesStrings.cameraUnavailable
          : null;
      _camera = camera && ProductScannerPage.supported;
      _match = null;
    });
    if (!_camera) _focus.requestFocus();
  }

  void _addProduct(Product product) {
    final error = widget.sales.add(product, product.units.single);
    if (error != null) {
      showProductMessage(context, error);
      return;
    }
    Navigator.pop(context, product);
  }

  Widget _guide() => Text(
    SalesStrings.guide,
    textAlign: TextAlign.center,
    style: _overlayText(BaseTextStyles.caption),
  );

  Widget _manualSearch() {
    if (_camera) {
      return BaseButton.decoratedLabel(
        appearance: BaseButtonAppearance.bell,
        onPressed: () => Navigator.pop(context),
        label: SalesStrings.searchByName,
      );
    }
    return saleAction(
      SalesStrings.searchByName,
      () => Navigator.pop(context),
      secondary: true,
    );
  }

  Widget _warning(BuildContext dialog, String code, bool camera) {
    final content = _warningContent(dialog, code, camera);
    if (widget.sales.isCashier) return BaseDialog.panel(child: content);
    return Dialog(
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: Colors.white,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: content,
      ),
    );
  }

  Widget _warningContent(BuildContext dialog, String code, bool camera) =>
      Column(
        spacing: 16,
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: BaseColor.notice,
            child: posIcon('alert', 24),
          ),
          Text(
            SalesStrings.notFound,
            textAlign: TextAlign.center,
            style: widget.sales.isCashier
                ? BaseTextStyles.sectionTitle
                : BaseTextStyles.screenTitle,
          ),
          saleChip('${SalesStrings.scanned}: $code', false),
          Text(
            SalesStrings.notFoundHint,
            textAlign: TextAlign.center,
            style: BaseTextStyles.caption,
          ),
          saleAction(
            camera ? SalesStrings.rescan : SalesStrings.tryAnother,
            () => Navigator.pop(dialog, true),
          ),
          saleAction(
            SalesStrings.searchByName,
            () => Navigator.pop(dialog, false),
            secondary: true,
          ),
        ],
      );
}
