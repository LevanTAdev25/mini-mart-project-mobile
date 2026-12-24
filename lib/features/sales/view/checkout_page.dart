import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mini_mart_flutter/features/sales/controller/sales_controller.dart';
import 'package:mini_mart_flutter/features/sales/model/sale.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key, required this.sales});

  final SalesController sales;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _discount = TextEditingController();
  final _cash = TextEditingController();
  SalePayment _payment = SalePayment.cash;
  SaleReceipt? _receipt;

  SalesController get _sales => widget.sales;
  int? get _cashAmount => ShiftCash.parseInput(_cash.text);

  @override
  void initState() {
    super.initState();
    _discount.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _discount.dispose();
    _cash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final receipt = _receipt;
    if (receipt != null) return _success(receipt);
    return Obx(_checkout);
  }

  Widget _checkout() {
    final pending = _sales.pending.value;
    final sending = _sales.isLoadingOverlay.value;
    final due = pending?.total ?? _sales.amountDue(_discount.text);
    final total = due ?? _sales.total;
    final error = due == null
        ? SalesStrings.discountError
        : _sales.checkoutError.value;
    return PopScope(
      canPop: !sending,
      child: ProductLayout(
        title: SalesStrings.cart,
        footer: SaleFooter(
          label: pending == null ? SalesStrings.pay : SalesStrings.pendingRetry,
          onPressed:
              due == null || sending || (pending == null && _sales.cart.isEmpty)
              ? null
              : _submit,
          icon: Icons.arrow_forward_rounded,
          loading: sending,
        ),
        body: IgnorePointer(
          ignoring: sending,
          child: _checkoutBody(pending, total, error),
        ),
      ),
    );
  }

  Widget _checkoutBody(SaleAttempt? pending, int total, String? error) =>
      ListView(
        padding: BaseSpacing.employeeAccountBody,
        children: [
          ProductHeading(
            eyebrow: SalesStrings.barcodeEyebrow,
            title: pending == null
                ? SalesStrings.cart
                : SalesStrings.pendingTitle,
            subtitle: pending == null
                ? SalesStrings.cartHint
                : SalesStrings.pendingHint,
          ),
          const SizedBox(height: BaseSpacing.space12),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: BaseSpacing.space12),
              child: ProductPanel(color: BaseColor.pink, child: Text(error)),
            ),
          if (pending == null) ..._cartLines() else ..._attemptDetails(pending),
          ..._summary(pending, total),
        ],
      );

  Widget _discountPanel(SaleAttempt? pending) => ProductPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space12,
      children: [
        ProductSection(
          title: InvoiceStrings.subtotal,
          trailing: saleMoney(
            pending == null ? _sales.total : pending.total + pending.discount,
          ),
        ),
        if (pending == null)
          ProductField(
            label: SalesStrings.discount,
            controller: _discount,
            suffixIcon: const Icon(
              Icons.local_offer_outlined,
              color: BaseColor.primary,
            ),
            inputFormatters: const [
              BaseMoneyInputFormatter(allowDecimal: false),
            ],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          )
        else
          ProductSection(
            title: InvoiceStrings.discount,
            trailing: saleMoney(pending.discount),
          ),
      ],
    ),
  );

  List<Widget> _summary(SaleAttempt? pending, int total) => [
    if (pending != null || _sales.cart.isNotEmpty) ...[
      _discountPanel(pending),
      const SizedBox(height: BaseSpacing.space12),
    ],
    BaseAmount(
      label: pending == null ? SalesStrings.amountDue : SalesStrings.total,
      amount: saleMoney(total),
    ),
    if (pending == null && _sales.cart.isNotEmpty) _paymentOptions(total),
  ];

  List<Widget> _cartLines() {
    if (_sales.cart.isEmpty) {
      return const [
        ProductPanel(child: Text(SalesStrings.emptyCart)),
        SizedBox(height: BaseSpacing.space8),
      ];
    }
    return [
      for (final line in _sales.cart.values)
        Padding(
          padding: const EdgeInsets.only(bottom: BaseSpacing.space8),
          child: _line(line),
        ),
    ];
  }

  Widget _line(SaleLine line) => ProductPanel(
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProductSection(title: line.product.name),
              Text('${line.unit.name} · ${saleMoney(line.unitPrice)}'),
            ],
          ),
        ),
        SaleQuantity(
          quantity: line.quantity,
          onAdd: () {
            final error = _sales.add(line.product, line.unit);
            if (error != null) showProductMessage(context, error);
          },
          onRemove: () => _sales.remove(line),
        ),
      ],
    ),
  );

  List<Widget> _attemptDetails(SaleAttempt pending) => [
    for (final payment in pending.payments)
      Padding(
        padding: const EdgeInsets.only(bottom: BaseSpacing.space8),
        child: ProductPanel(
          child: ProductSection(
            title: payment.$1 == 'CASH'
                ? SalesStrings.cashAmount
                : SalesStrings.bankAmount,
            trailing: saleMoney(payment.$2),
          ),
        ),
      ),
  ];

  Widget _paymentOptions(int total) => Padding(
    padding: const EdgeInsets.only(top: BaseSpacing.space12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space8,
      children: [
        const ProductSection(title: SalesStrings.payment),
        Wrap(
          spacing: BaseSpacing.space8,
          children: [
            _choice(SalePayment.cash, SalesStrings.cash),
            _choice(SalePayment.bank, SalesStrings.bank),
            _choice(SalePayment.split, SalesStrings.split, enabled: total > 1),
          ],
        ),
        if (_payment == SalePayment.split) _splitPayment(total),
      ],
    ),
  );

  Widget _choice(SalePayment value, String label, {bool enabled = true}) =>
      ChoiceChip(
        showCheckmark: false,
        selectedColor: BaseColor.lime,
        avatar: Icon(switch (value) {
          SalePayment.cash => Icons.payments_outlined,
          SalePayment.bank => Icons.account_balance_outlined,
          SalePayment.split => Icons.call_split,
        }, size: 18),
        label: Text(label),
        selected: _payment == value,
        onSelected: enabled ? (_) => setState(() => _payment = value) : null,
      );

  Widget _splitPayment(int total) {
    final cash = _cashAmount;
    return Column(
      spacing: BaseSpacing.space8,
      children: [
        TextField(
          controller: _cash,
          onChanged: (_) => setState(() {}),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: SalesStrings.cashAmount,
            helperText: SalesStrings.splitHint,
            helperMaxLines: 2,
          ),
        ),
        if (cash != null && cash > 0 && cash < total)
          ProductSection(
            title: SalesStrings.bankAmount,
            trailing: saleMoney(total - cash),
          ),
      ],
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final receipt = await _sales.submit(
      _payment,
      cash: _cashAmount,
      discount: _discount.text,
    );
    if (mounted && receipt != null) setState(() => _receipt = receipt);
  }

  Widget _success(SaleReceipt receipt) => ProductLayout(
    title: SalesStrings.title,
    footer: SaleFooter(
      label: SalesStrings.newOrder,
      onPressed: () => Navigator.of(context).pop(true),
      icon: Icons.arrow_forward_rounded,
    ),
    body: ListView(
      padding: BaseSpacing.employeeAccountBody,
      children: [
        const Icon(
          Icons.check_circle_outline,
          color: BaseColor.primary,
          size: 52,
        ),
        const SizedBox(height: BaseSpacing.space12),
        ProductHeading(
          eyebrow: SalesStrings.barcodeEyebrow,
          title: SalesStrings.success,
          subtitle: '${SalesStrings.orderCode} · ${receipt.code}',
        ),
        const SizedBox(height: BaseSpacing.space12),
        ProductPanel(
          color: BaseColor.lime,
          child: ProductSection(
            title: SalesStrings.total,
            trailing: saleMoney(receipt.total),
          ),
        ),
        const SizedBox(height: BaseSpacing.space12),
        _viewInvoice(receipt),
      ],
    ),
  );

  Widget _viewInvoice(SaleReceipt receipt) => OutlinedButton.icon(
    onPressed: () =>
        Get.toNamed<void>(AppPages.invoiceDetail, arguments: receipt.id),
    icon: const Icon(Icons.receipt_long_outlined),
    label: const Text(InvoiceStrings.view),
  );
}
