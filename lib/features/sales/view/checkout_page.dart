import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/features/invoice/view/invoice_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/dialog/base_dialog.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/sales/view/vietqr_page.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/form/base_money_input_formatter.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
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
  final _splitForm = GlobalKey<FormState>();
  SalePayment _payment = SalePayment.cash;
  bool get _isTransfer =>
      _payment == SalePayment.bank || _payment == SalePayment.vietQr;

  SalesController get _sales => widget.sales;
  int? get _cashAmount => ShiftCash.parseInput(_cash.text);

  @override
  void initState() {
    super.initState();
    if (_sales.isCashier) _cash.addListener(_cashChanged);
    _discount.addListener(() {
      if (mounted) setState(() {});
    });
  }

  void _cashChanged() {
    if (!mounted) return;
    _sales.checkoutError.value = null;
    setState(() {});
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
    final pending = _sales.checkoutPending;
    final qr = pending?.qr;
    if (qr != null) {
      return VietQrPage(sales: _sales, qr: qr, onCheck: _checkQr);
    }
    final sending = _sales.isLoadingOverlay.value;
    final due = pending?.total ?? _sales.amountDue(_discount.text);
    final error = due == null
        ? SalesStrings.discountError
        : _sales.checkoutError.value;
    final overlay = sending && _sales.isCashier;
    final page = saleLayout(
      context,
      title: SalesStrings.checkTitle,
      subtitle: _checkoutSubtitle(pending),
      body: IgnorePointer(
        ignoring: sending,
        child: _checkoutBody(pending, due, error, sending && !overlay),
      ),
    );
    return _paymentOverlay(page, sending, overlay);
  }

  Widget _paymentOverlay(Widget page, bool sending, bool overlay) {
    return PopScope(
      canPop: !sending,
      child: Stack(
        fit: StackFit.expand,
        children: [
          page,
          if (overlay) ...[
            const ModalBarrier(
              dismissible: false,
              color: BaseColor.loadingScrim,
            ),
            Center(
              child: BaseDialog.loading(
                title: SalesStrings.processing,
                message: SalesStrings.processingHint,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String? _checkoutSubtitle(SaleAttempt? pending) {
    if (_sales.isCashier) return null;
    final shift = pending?.payload['shiftId'] ?? _sales.shiftId.value;
    if (shift == null) return SalesStrings.shiftChanged;
    return '${SalesStrings.shift}$shift · ${SalesStrings.safe}';
  }

  Widget _summary(int? due) => salePanel(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        const Text(SalesStrings.details, style: BaseTextStyles.sectionTitle),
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
          style: BaseTextStyles.caption,
        ),
      ),
      Text(saleMoney(line.total), style: BaseTextStyles.itemTitle),
    ],
  );

  Widget _pending(SaleAttempt pending) => salePanel(
    Column(
      spacing: 10,
      children: [
        Text(SalesStrings.pendingTitle, style: BaseTextStyles.sectionTitle),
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
        Text(SalesStrings.payment, style: BaseTextStyles.sectionTitle),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _choice(SalePayment.cash, SalesStrings.cash),
            saleChip(
              SalesStrings.bank,
              _isTransfer,
              onTap: () => _selectPayment(SalePayment.vietQr),
            ),
            _choice(SalePayment.split, SalesStrings.split),
          ],
        ),
        if (_isTransfer) ..._transferOptions(),
        if (_payment == SalePayment.split)
          ..._split(due)
        else
          _paymentRow(_payment == SalePayment.cash, due),
      ],
    ),
  );

  List<Widget> _transferOptions() => [
    Text(SalesStrings.transferMode, style: BaseTextStyles.itemTitle),
    Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _choice(SalePayment.vietQr, SalesStrings.vietQr),
        _choice(SalePayment.bank, SalesStrings.manualTransfer),
      ],
    ),
    Text(
      _payment == SalePayment.bank
          ? SalesStrings.manualHint
          : SalesStrings.transferQrHint,
      style: BaseTextStyles.body,
    ),
  ];

  Widget _choice(SalePayment method, String name) =>
      saleChip(name, _payment == method, onTap: () => _selectPayment(method));

  void _selectPayment(SalePayment method) {
    _sales.checkoutError.value = null;
    setState(() => _payment = method);
  }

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

  Widget _cashierSplitField(int due) => Form(
    key: _splitForm,
    child: BaseTextFormField(
      label: SalesStrings.cashAmount,
      hintText: StringValue.shiftOpeningHint,
      controller: _cash,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (value) => SalesController.validateSplitCash(
        ShiftCash.parseInput(value ?? ''),
        due,
      ),
      prefixIcon: Padding(
        padding: const EdgeInsets.all(12),
        child: posIcon('wallet', 16),
      ),
    ),
  );

  List<Widget> _split(int due) {
    final cash = _cashAmount;
    final valid = SalesController.validateSplitCash(cash, due) == null;
    return [
      if (_sales.isCashier)
        _cashierSplitField(due)
      else
        _amountInput(_cash, SalesStrings.cashAmount),
      _paymentRow(false, valid ? due - cash! : 0),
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
                  style: BaseTextStyles.caption.copyWith(
                    color: BaseColor.posGreen,
                  ),
                ),
              ),
            ],
          ),
        )
      else if (!_sales.isCashier)
        Text(
          SalesStrings.splitHint,
          style: BaseTextStyles.caption.copyWith(color: BaseColor.pos),
        ),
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
            style: BaseTextStyles.caption,
          ),
        ),
        Text(saleMoney(amount), style: BaseTextStyles.itemTitle),
      ],
    ),
  );

  Future<void> _submit() async {
    if (_sales.isLoadingOverlay.value) return;
    FocusScope.of(context).unfocus();
    if (_splitForm.currentState?.validate() == false) return;
    final receipt = await _sales.submit(
      _payment,
      cash: _cashAmount,
      discount: _discount.text,
      reason: _reason.text,
    );
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (receipt != null) return _showSuccess(receipt);
    final error = _sales.checkoutError.value;
    if (!_sales.isCashier || error == null) return;
    await showDialog<void>(
      context: context,
      builder: (dialog) => BaseDialog(
        cashier: true,
        title: _sales.pending.value == null
            ? SalesStrings.failed
            : SalesStrings.unconfirmed,
        message: error,
        icon: Icons.error_outline,
        actionLabel: StringValue.accountClose,
        onAction: () => Navigator.pop(dialog),
      ),
    );
  }

  Future<void> _checkQr({bool cancel = false}) async {
    final receipt = await _sales.checkQr(cancel: cancel);
    if (receipt != null) await _showSuccess(receipt);
  }

  Future<void> _showSuccess(SaleReceipt receipt) async {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: _sales.isCashier
            ? BaseDialog.panel(child: _confirmation(dialogContext, receipt))
            : Dialog(
                elevation: 0,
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

  String _paymentLabel(int due) {
    final label = switch (_payment) {
      SalePayment.vietQr when due > 0 => SalesStrings.createQr,
      SalePayment.bank when due > 0 => SalesStrings.manualReceived,
      _ => SalesStrings.pay,
    };
    return '$label · ${saleMoney(due)}';
  }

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
          Text(
            error,
            style: BaseTextStyles.body.copyWith(color: BaseColor.pos),
          ),
        if (sending)
          const LinearProgressIndicator()
        else
          saleAction(
            pending == null
                ? _paymentLabel(due ?? 0)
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
          Text(
            SalesStrings.success,
            style: _sales.isCashier
                ? BaseTextStyles.sectionTitle
                : BaseTextStyles.screenTitle,
          ),
          Text(
            saleMoney(receipt.total),
            style: BaseTextStyles.metric.copyWith(color: BaseColor.pos),
          ),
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
