import 'package:mini_mart_flutter/features/invoice/view/invoice_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/features/sales/view/vietqr_page.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:mini_mart_flutter/const/base_color.dart';

import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';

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
  final _reason = TextEditingController();
  final _cash = TextEditingController();
  SalePayment _payment = SalePayment.cash;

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
    _reason.dispose();
    _cash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Obx(_checkout);

  Widget _checkout() {
    final pending = _sales.pending.value;
    final qr = pending?.qr;
    if (qr != null) {
      return VietQrPage(sales: _sales, qr: qr, onPaid: _showSuccess);
    }
    final sending = _sales.isLoadingOverlay.value;
    final due = pending?.total ?? _sales.amountDue(_discount.text);
    final error = due == null
        ? SalesStrings.discountError
        : _sales.checkoutError.value;
    final shift = pending?.payload['shiftId'] ?? _sales.shiftId.value;
    return PopScope(
      canPop: !sending,
      child: saleLayout(
        context,
        title: SalesStrings.checkTitle,
        subtitle: shift == null
            ? SalesStrings.shiftChanged
            : '${SalesStrings.shift}$shift · ${SalesStrings.safe}',
        body: IgnorePointer(
          ignoring: sending,
          child: _checkoutBody(pending, due, error, sending),
        ),
      ),
    );
  }

  Widget _summary(int? due) => salePanel(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          '${SalesStrings.details} (${_sales.cart.length})',
          style: posBold(13),
        ),
        if (_sales.cart.isEmpty) const Text(SalesStrings.emptyCart),
        for (final line in _sales.cart.values) _line(line),
        const Divider(height: 1, color: BaseColor.posLine),
        if (_sales.canDiscount) ...[
          saleRow(InvoiceStrings.subtotal, saleMoney(_sales.total)),
          _amountInput(_discount, SalesStrings.discount),
          if (due != null && due < _sales.total)
            TextFormField(
              controller: _reason,
              maxLength: 500,
              decoration: const InputDecoration(labelText: SalesStrings.reason),
            ),
        ] else
          saleRow(SalesStrings.managerDiscount, saleMoney(0)),
        saleRow(
          SalesStrings.amountDue,
          saleMoney(due ?? _sales.total),
          strong: true,
        ),
      ],
    ),
  );

  Widget _line(SaleLine line) => Row(
    spacing: 10,
    children: [
      Expanded(
        child: Text(
          '${line.quantity} × ${line.unit.name} ${line.product.name}',
          style: posText(12, color: BaseColor.posMuted),
        ),
      ),
      Text(saleMoney(line.total), style: posBold(12)),
    ],
  );

  Widget _pending(SaleAttempt pending) => salePanel(
    Column(
      spacing: 10,
      children: [
        Text(SalesStrings.pendingTitle, style: posBold(16)),
        const Text(SalesStrings.pendingHint),
        if (pending.discount > 0)
          saleRow(InvoiceStrings.discount, saleMoney(pending.discount)),
        ..._breakdown(pending.payments),
        saleRow(SalesStrings.total, saleMoney(pending.total), strong: true),
      ],
    ),
  );

  List<Widget> _breakdown(List<(String, int)> payments) => [
    for (final part in payments)
      saleRow(
        part.$1 == 'CASH' ? SalesStrings.cash : SalesStrings.bank,
        saleMoney(part.$2),
      ),
  ];

  Widget _options(int due) => salePanel(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(SalesStrings.payment, style: posBold(13)),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _choice(SalePayment.cash, SalesStrings.cash),
            _choice(SalePayment.bank, SalesStrings.bank),
            _choice(SalePayment.vietQr, SalesStrings.vietQr),
            _choice(SalePayment.split, SalesStrings.split),
          ],
        ),
        if (_payment == SalePayment.split)
          ..._split(due)
        else
          _paymentRow(_payment == SalePayment.cash, due),
      ],
    ),
  );

  Widget _choice(SalePayment method, String name) => saleChip(
    name,
    _payment == method,
    onTap: () {
      _sales.checkoutError.value = null;
      setState(() => _payment = method);
    },
  );

  Widget _amountInput(TextEditingController input, String label) =>
      TextFormField(
        controller: input,
        inputFormatters: input == _discount
            ? const [BaseMoneyInputFormatter(allowDecimal: false)]
            : null,
        keyboardType: TextInputType.numberWithOptions(
          decimal: input != _discount,
        ),
        onChanged: (_) {
          _sales.checkoutError.value = null;
          setState(() {});
        },
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: input == _cash
              ? Padding(
                  padding: const EdgeInsets.all(12),
                  child: posIcon('wallet', 16),
                )
              : null,
        ),
      );

  List<Widget> _split(int due) {
    final cash = _cashAmount;
    final valid = cash != null && cash > 0 && cash < due;
    return [
      _amountInput(_cash, SalesStrings.cashAmount),
      _paymentRow(false, valid ? due - cash : 0),
      if (valid)
        Container(
          color: BaseColor.posMint,
          padding: const EdgeInsets.all(10),
          child: Row(
            spacing: 8,
            children: [
              posIcon('checkcircle', 16),
              Expanded(
                child: Text(
                  '${SalesStrings.matched} ${saleMoney(due)}',
                  style: posText(11, color: BaseColor.posGreen),
                ),
              ),
            ],
          ),
        )
      else
        Text(SalesStrings.splitHint, style: posText(11, color: BaseColor.pos)),
    ];
  }

  Widget _paymentRow(bool cash, int amount) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: BaseColor.loginFill,
      border: Border.all(color: BaseColor.loginBorder),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      spacing: 10,
      children: [
        posIcon(cash ? 'wallet' : 'bank', 16),
        Expanded(
          child: Text(
            cash ? SalesStrings.cash : SalesStrings.bank,
            style: posText(12),
          ),
        ),
        Text(saleMoney(amount), style: posBold(14)),
      ],
    ),
  );

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final receipt = await _sales.submit(
      _payment,
      cash: _cashAmount,
      discount: _discount.text,
      reason: _reason.text,
    );
    if (receipt != null) await _showSuccess(receipt);
  }

  Future<void> _showSuccess(SaleReceipt receipt) async {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: Dialog(
          insetPadding: const EdgeInsets.all(16),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: _confirmation(dialogContext, receipt),
          ),
        ),
      ),
    );
  }

  void _newOrder(BuildContext dialogContext) {
    if (!mounted || ModalRoute.of(dialogContext)?.isCurrent != true) return;
    Navigator.pop(dialogContext);
    Navigator.pop(context, true);
  }

  Widget _paidDetails() => salePanel(
    Column(
      spacing: 8,
      children: [
        ..._breakdown(_sales.paid),
        saleRow(SalesStrings.stockOut, SalesStrings.fefo),
      ],
    ),
    padding: 12,
  );

  Widget _checkoutBody(
    SaleAttempt? pending,
    int? due,
    String? error,
    bool sending,
  ) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (pending == null) _summary(due) else _pending(pending),
        if (pending == null && due != null && due > 0) _options(due),
        if (error != null)
          Text(error, style: posText(13, color: BaseColor.pos)),
        if (sending)
          const LinearProgressIndicator()
        else
          saleAction(
            pending == null
                ? '${SalesStrings.pay} · ${saleMoney(due ?? 0)}'
                : SalesStrings.pendingRetry,
            due == null ||
                    (pending == null &&
                        (_sales.cart.isEmpty || _sales.shiftId.value == null))
                ? null
                : _submit,
          ),
      ],
    ),
  );

  Widget _confirmation(BuildContext dialogContext, SaleReceipt receipt) =>
      Column(
        spacing: 14,
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: BaseColor.posMint,
            child: posIcon('success', 28),
          ),
          Text(SalesStrings.success, style: posBold(18)),
          Text(saleMoney(receipt.total), style: posBold(26, BaseColor.pos)),
          saleChip('${SalesStrings.orderCode}: ${receipt.code}', false),
          _paidDetails(),
          saleAction(SalesStrings.newOrder, () => _newOrder(dialogContext)),
          saleAction(
            InvoiceStrings.view,
            () => showInvoiceSheet(dialogContext, receipt.id),
            secondary: true,
          ),
        ],
      );
}
