import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_bottom_sheet.dart';
import 'package:mini_mart_flutter/base/appbar/base_account_menu.dart';
import 'package:mini_mart_flutter/base/widget/base_network_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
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
  const SalesPage({super.key, this.onChanged});
  final VoidCallback? onChanged;

  @override
  State<SalesPage> createState() => SalesPageState();
}

class SalesPageState extends State<SalesPage> {
  final _sales = Get.find<SalesController>();
  bool _scanOnOpen = false;
  final _selection = <int, int>{};
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BaseNetworkRefresh(
    controller: _sales,
    refresh: _sales.load,

    child: _bodyWithStatus(context),
  );

  Widget _bodyWithStatus(BuildContext context) => Obx(() {
    final loading = _sales.isShowLoading.value;
    final pending = _sales.pending.value;
    final error = _sales.loadError.value;
    final active = _sales.shiftId.value != null;
    final ready = !loading && error == null && pending == null && active;
    if (ready && _scanOnOpen) {
      _scanOnOpen = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            TickerMode.valuesOf(context).enabled &&
            ModalRoute.of(context)?.isCurrent == true) {
          _openLookup(scanOnOpen: true);
        }
      });
    }
    return saleLayout(
      context,
      subtitle: active && !_sales.isCashier
          ? '${SalesStrings.shift}${_sales.shiftId.value} · ${SalesStrings.live}'
          : null,
      title: SalesStrings.pos,
      body: _body(loading, pending, error, active),
      footer: ready ? _nav() : null,
    );
  });

  Widget _body(bool loading, SaleAttempt? pending, String? error, bool active) {
    if (loading) return _catalog(loading: true);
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
      BaseButton(width: double.infinity, label: action, onPressed: next),
    ],
  );

  Widget _catalog({bool loading = false}) {
    final visible = _sales.visibleProducts;
    final count = visible.length;
    return RefreshIndicator(
      color: BaseColor.tetBurgundy,
      onRefresh: _sales.load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: loading
            ? 1
            : count == 0
            ? 2
            : count + 1,
        itemBuilder: (_, i) {
          if (loading) return _catalogSkeleton();
          if (i == 0) return _heading();
          if (count == 0) return salePanel(const Text(SalesStrings.noProducts));

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _product(visible[i - 1]),
          );
        },
      ),
    );
  }

  Widget _catalogSkeleton() => Column(
    spacing: BaseSpacing.space12,
    children: [
      BaseSkeleton(
        placeholder: Row(
          spacing: BaseSpacing.space8,
          children: [
            Expanded(child: BaseSkeleton.block(height: 44, radius: 12)),
            BaseSkeleton.block(width: 44, height: 44, radius: 12),
          ],
        ),
        child: const SizedBox(height: 44, width: double.infinity),
      ),
      for (var i = 0; i < 3; i++)
        salePanel(BaseSkeleton.rows(height: 80, count: 1), padding: 10),
    ],
  );

  Widget _heading() => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: TextField(
            controller: _search,
            onChanged: (value) => _sales.query.value = value,
            style: BaseTextStyles.body,
            decoration: InputDecoration(
              hintText: SalesStrings.search,
              fillColor: Colors.white,
              prefixIcon: BaseButton.action(
                role: BaseButtonRole.icon,
                tooltip: SalesStrings.barcodeTitle,
                onPressed: _openLookup,
                icon: posIcon('search', 16),
              ),
            ),
          ),
        ),
        _scanButton(false),
      ],
    ),
  );

  Widget _scanButton(bool center) => Tooltip(
    message: SalesStrings.scan,
    child: BaseButton.decorated(
      appearance: center
          ? BaseButtonAppearance.scan
          : BaseButtonAppearance.flatPrimary,
      semanticLabel: SalesStrings.scan,
      onPressed: () => _openLookup(scanOnOpen: true),
      width: center ? 48 : 44,
      height: center ? 48 : 44,
      child: posIcon(center ? 'scan1' : 'scan', center ? 24 : 20),
    ),
  );

  Widget _product(Product p) => Obx(() {
    final selected =
        p.units.firstWhereOrNull((u) => u.id == _selection[p.id]) ??
        p.units.firstOrNull;
    final line = _sales.cart[selected?.id];
    final active = _sales.cart.values.any((l) => l.product.id == p.id);
    return salePanel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          _productHeader(p, selected, line),
          if (selected == null) const Text(SalesStrings.unitUnavailable),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final u in p.units)
                saleChip(
                  '${u.name} · ${salePrice(u.price)}',
                  selected == u && (active || _selection.containsKey(p.id)),
                  onTap: () => setState(() => _selection[p.id] = u.id),
                ),
            ],
          ),
        ],
      ),
      active: active,
      padding: 10,
    );
  });

  Widget _stock(Product p) {
    final qty = p.availableBaseQty;
    final low = qty != null && qty <= p.threshold;
    final stock = qty == null
        ? SalesStrings.stockUnavailable
        : '${SalesStrings.stock}: $qty ${p.baseUnit}';
    final suffix = low ? ' (${SalesStrings.low})' : '';
    return Text(
      '${p.sku} · $stock$suffix',
      style: BaseTextStyles.caption.copyWith(
        color: low ? Colors.deepOrange : BaseColor.posMuted,
      ),
    );
  }

  Widget _cartButton() {
    if (_sales.count == 0) return const SizedBox.shrink();
    const appearance = BaseButtonAppearance.flatPrimary;
    const height = 60.0;
    final border =
        appearance
            .decoration(false, height)
            ?.padding
            .resolve(Directionality.of(context)) ??
        EdgeInsets.zero;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: BaseButton.decorated(
        appearance: appearance,
        width: double.infinity,
        height: height,
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 12) - border,
        onPressed: _openCheckout,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 8,
          children: [
            _cartTotal(),
            Flexible(child: _checkoutLabel()),
          ],
        ),
      ),
    );
  }

  Widget _cartTotal() => Expanded(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BaseFitText(
          '${_sales.count} ${SalesStrings.inCart}',
          style: BaseTextStyles.caption.copyWith(
            color: BaseColor.splashGold,
            height: 14 / 12,
          ),
        ),
        BaseFitText(
          saleMoney(_sales.total),
          style: BaseTextStyles.sectionTitle.copyWith(
            color: Colors.white,
            height: 20 / 16,
          ),
        ),
      ],
    ),
  );

  Widget _nav() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Obx(_cartButton),
      ),
      if (!_sales.isCashier)
        posNavigation(
          CashierTab.sales,
          _navigate,
          scanButton: _scanButton(true),
        ),
    ],
  );

  Future<void> _navigate(CashierTab tab) async {
    if (!_sales.canAct) return;
    if (tab == CashierTab.sales) {
      if (_sales.count > 0) return _openCheckout();
      return _sales.load();
    }
    if (tab == CashierTab.home) {
      await Navigator.maybePop(context);
      return;
    }
    if (tab == CashierTab.profile) return _profileMenu();
    await Get.toNamed<void>(AppPages.invoices);
  }

  Future<void> requestScan() async {
    if (!_sales.canAct ||
        _sales.pending.value != null ||
        _sales.loadError.value != null) {
      return;
    }
    if (_sales.isShowLoading.value) {
      _scanOnOpen = true;
      return;
    }
    if (_sales.shiftId.value != null) return _openLookup(scanOnOpen: true);
    _scanOnOpen = true;
    await _openShift();
    if (mounted && _sales.shiftId.value == null) _scanOnOpen = false;
  }

  void _profileMenu() {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => const SafeArea(
        child: ListTile(
          title: Text(SalesStrings.profile),
          trailing: BaseAccountMenu(),
        ),
      ),
    );
  }

  void _add(Product product, ProductUnit unit) {
    final error = _sales.add(product, unit);
    if (error != null) showProductMessage(context, error);
  }

  Future<void> _openShift() async {
    if (!_sales.canAct) return;
    await showShiftSheet(context);
    if (!mounted) return;
    widget.onChanged?.call();
    await _sales.load();
  }

  Future<void> _openLookup({bool scanOnOpen = false}) async {
    if (!_sales.canAct) return;
    FocusScope.of(context).unfocus();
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
    final message =
        '${SalesStrings.addedToCart}: ${product.name} · $quantity ${unit.name}';
    BaseSnackBar.success(context, message);
  }

  Future<void> _openCheckout() async {
    if (!_sales.canAct) return;
    _sales.checkoutError.value = null;
    final paid = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CheckoutPage(sales: _sales)),
    );
    if (mounted && paid == true) widget.onChanged?.call();
    if (mounted && !_sales.isLoadingOverlay.value) {
      await _sales.load();
    }
  }

  Widget _productHeader(Product p, ProductUnit? selected, SaleLine? line) =>
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: BaseTextStyles.itemTitle),
                _stock(p),
              ],
            ),
          ),
          if (selected != null)
            saleQuantity(
              line?.quantity ?? 0,
              () => _add(p, selected),
              line == null ? null : () => _sales.remove(line),
            ),
        ],
      );

  Widget _checkoutLabel() => Container(
    padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Flexible(
          child: BaseFitText(
            SalesStrings.checkout,
            style: BaseTextStyles.button.copyWith(color: BaseColor.pos),
          ),
        ),
        posIcon('chevronright', 13),
      ],
    ),
  );
}
