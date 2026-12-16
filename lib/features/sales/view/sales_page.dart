import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/button/base_primary_button.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mini_mart_flutter/features/sales/controller/sales_controller.dart';
import 'package:mini_mart_flutter/features/sales/model/sale.dart';
import 'package:mini_mart_flutter/features/sales/view/checkout_page.dart';
import 'package:mini_mart_flutter/features/sales/view/sale_lookup_page.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';

class SalesPage extends StatefulWidget {
  const SalesPage({super.key});

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  final _sales = Get.find<SalesController>();
  final _selection = <int, int>{};
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final loading = _sales.isShowLoading.value;
    final pending = _sales.pending.value;
    final error = _sales.loadError.value;
    final active = _sales.shiftId.value != null;
    final ready = !loading && error == null && pending == null && active;
    return ProductLayout(
      title: SalesStrings.title,
      body: _body(loading, pending, error, active),
      footer: ready ? _cartButton() : null,
    );
  });

  Widget _body(bool loading, SaleAttempt? pending, String? error, bool active) {
    if (loading) return Center(child: BaseWidget.buildLoading());
    if (error != null) {
      return _notice(error, SalesStrings.retry, _sales.load);
    }
    if (pending != null) {
      return _notice(
        SalesStrings.pendingHint,
        SalesStrings.pendingReview,
        _openCheckout,
      );
    }
    if (!active) {
      return _notice(
        SalesStrings.shiftHint,
        SalesStrings.openShift,
        _openShift,
        title: SalesStrings.shiftRequired,
      );
    }
    return _catalog();
  }

  Widget _notice(
    String message,
    String action,
    VoidCallback next, {
    String? title,
  }) => ListView(
    padding: BaseSpacing.employeeAccountBody,
    children: [
      if (title != null) ProductSection(title: title),
      ProductPanel(child: Text(message)),
      const SizedBox(height: BaseSpacing.space12),
      BasePrimaryButton(label: action, onPressed: next),
    ],
  );

  Widget _catalog() {
    final visible = _sales.visibleProducts;
    return ListView.builder(
      padding: BaseSpacing.employeeAccountBody,
      itemCount: visible.isEmpty ? 2 : visible.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) return _heading();
        if (visible.isEmpty) {
          return const ProductPanel(child: Text(SalesStrings.noProducts));
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: BaseSpacing.space8),
          child: _product(visible[index - 1]),
        );
      },
    );
  }

  Widget _heading() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: BaseSpacing.space10,
    children: [
      const ProductHeading(
        eyebrow: SalesStrings.shiftOpen,
        title: SalesStrings.addTitle,
        subtitle: SalesStrings.addHint,
      ),
      BasePrimaryButton(
        label: SalesStrings.scan,
        trailingIcon: Icons.qr_code_scanner,
        onPressed: () => _openLookup(scanOnOpen: true),
      ),
      TextField(
        controller: _search,
        onChanged: (query) => _sales.query.value = query,
        decoration: InputDecoration(
          hintText: SalesStrings.search,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            tooltip: SalesStrings.barcodeTitle,
            icon: const Icon(Icons.qr_code_scanner, color: BaseColor.primary),
            onPressed: _openLookup,
          ),
        ),
      ),
      const SizedBox(height: BaseSpacing.space2),
    ],
  );

  Widget _product(Product product) => Obx(() {
    final selected =
        product.units.firstWhereOrNull(
          (unit) => unit.id == _selection[product.id],
        ) ??
        product.units.firstOrNull;
    final current = _sales.cart[selected?.id];
    final inCart = _sales.cart.values.any(
      (line) => line.product.id == product.id,
    );
    return ProductPanel(
      color: inCart ? BaseColor.lavender : BaseColor.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _productHeader(product, selected, current),
          if (product.units.length > 1) _unitChoices(product, selected),
        ],
      ),
    );
  });

  Widget _productHeader(Product product, ProductUnit? unit, SaleLine? line) =>
      Row(
        children: [
          const CircleAvatar(
            backgroundColor: BaseColor.paleLavender,
            foregroundColor: BaseColor.primary,
            child: Icon(Icons.inventory_2_outlined),
          ),
          const SizedBox(width: BaseSpacing.space10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProductSection(title: product.name),
                Text(
                  unit == null
                      ? SalesStrings.unitUnavailable
                      : '${salePrice(unit.price)} / ${unit.name}',
                ),
              ],
            ),
          ),
          if (unit != null)
            SaleQuantity(
              quantity: line?.quantity ?? 0,
              onAdd: () => _add(product, unit),
              onRemove: line == null ? null : () => _sales.remove(line),
            ),
        ],
      );

  Widget _unitChoices(Product product, ProductUnit? selected) => Wrap(
    spacing: BaseSpacing.space6,
    children: [
      for (final unit in product.units)
        ChoiceChip(
          label: Text('${unit.name} · ${salePrice(unit.price)}'),
          selected: unit.id == selected?.id,
          onSelected: (_) => setState(() => _selection[product.id] = unit.id),
        ),
    ],
  );

  Widget _cartButton() => SaleFooter(
    label:
        '${SalesStrings.cart} · ${_sales.count}     ${saleMoney(_sales.total)}',
    onPressed: _sales.count == 0 ? null : _openCheckout,
    icon: Icons.arrow_forward_rounded,
  );

  void _add(Product product, ProductUnit unit) {
    final error = _sales.add(product, unit);
    if (error != null) showProductMessage(context, error);
  }

  Future<void> _openShift() async {
    if (!_sales.canAct) return;
    await Get.toNamed<void>(AppPages.shifts);
    if (mounted) await _sales.load();
  }

  Future<void> _openLookup({bool scanOnOpen = false}) async {
    if (!_sales.canAct) return;
    final product = await Navigator.of(context).push<Product>(
      MaterialPageRoute(
        builder: (_) => SaleLookupPage(sales: _sales, scanOnOpen: scanOnOpen),
      ),
    );
    if (!mounted || product == null) return;
    final unit = product.units.single;
    setState(() => _selection[product.id] = unit.id);
    final quantity = _sales.cart[unit.id]?.quantity;
    if (quantity == null) return;
    showProductMessage(
      context,
      '${SalesStrings.addedToCart}: ${product.name} · $quantity ${unit.name}',
    );
  }

  Future<void> _openCheckout() async {
    if (!_sales.canAct) return;
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CheckoutPage(sales: _sales)),
    );
    if (mounted && (completed == true || _sales.shiftId.value == null)) {
      await _sales.load();
    }
  }
}
