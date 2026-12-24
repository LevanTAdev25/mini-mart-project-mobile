import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/manager_invoice_strings.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/invoice/view/manager_invoice_layout.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart'
    show saleMoney;
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_widgets.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

typedef RefundRequest = ({String note, bool cash, int? shift});

Future<RefundRequest?> showManagerRefundPage(
  BuildContext context,
  Invoice order, {
  required bool canRefundCash,
  Future<int?> Function()? loadShift,
}) => Navigator.of(context, rootNavigator: true).push<RefundRequest>(
  MaterialPageRoute(
    builder: (_) =>
        _RefundPage(order, canRefundCash: canRefundCash, loadShift: loadShift),
  ),
);

class _RefundPage extends StatefulWidget {
  const _RefundPage(this.order, {required this.canRefundCash, this.loadShift});
  final Invoice order;
  final bool canRefundCash;
  final Future<int?> Function()? loadShift;

  @override
  State<_RefundPage> createState() => _RefundPageState();
}

class _RefundPageState extends State<_RefundPage> {
  final _note = TextEditingController();
  bool _cash = false;
  int? _shift;

  @override
  void initState() {
    super.initState();
    _findShift();
  }

  /// The card stays generic when the open shift cannot be read.
  Future<void> _findShift() async {
    try {
      final shift = await widget.loadShift?.call();
      if (mounted) setState(() => _shift = shift);
    } catch (_) {}
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ManagerPageLayout(
    title: ManagerInvoiceStrings.refundTitle,
    body: SingleChildScrollView(
      padding: managerListPadding(context),
      child: _form(widget.order),
    ),
  );

  Widget _form(Invoice order) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: BaseSpacing.space12,
    children: [
      Text(
        ManagerInvoiceStrings.items(order.code, order.items.length),
        style: BaseTextStyles.sectionTitle,
      ),
      _payments(order),
      if (widget.canRefundCash) _methods(),
      _sliding(order),
      _confirmButton(order),
      ManagerSecondaryButton(
        muted: true,
        label: InvoiceStrings.cancel,
        onPressed: () => Navigator.pop(context),
      ),
    ],
  );

  /// The details of the chosen method slide in from its side of the switch.
  Widget _sliding(Invoice order) => ClipRect(
    child: AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: _slide,
      child: KeyedSubtree(key: ValueKey(_cash), child: _method(order)),
    ),
  );

  Widget _slide(Widget child, Animation<double> animation) {
    final fromLeft = child.key == const ValueKey(true);
    return SlideTransition(
      position: Tween(
        begin: Offset(fromLeft ? -1 : 1, 0),
        end: Offset.zero,
      ).animate(animation),
      child: FadeTransition(opacity: animation, child: child),
    );
  }

  Widget _method(Invoice order) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: BaseSpacing.space12,
    children: [
      _reason(order),
      ManagerNoticeBanner(
        message: _cash
            ? ManagerInvoiceStrings.cashFromShift
            : ManagerInvoiceStrings.bankFirst(saleMoney(order.total)),
        icon: StringIcon.icAlert,
      ),
      const ManagerNoticeBanner(message: InvoiceStrings.refundWarning),
    ],
  );

  Widget _payments(Invoice order) => ManagerProductCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space8,
      children: [
        const Text(
          ManagerInvoiceStrings.originalPayment,
          style: BaseTextStyles.sectionTitle,
        ),
        for (final payment in order.payments)
          ManagerInfoRow(
            InvoiceStrings.method(payment.method),
            saleMoney(payment.amount),
          ),
        const Divider(height: 9, color: BaseColor.tetGoldBorder),
        ManagerInfoRow(
          InvoiceStrings.refundTotal,
          saleMoney(order.total),
          valueColor: BaseColor.tetBurgundy,
          emphasized: true,
        ),
      ],
    ),
  );

  Widget _methods() => ManagerSegmented<bool>(
    values: const [true, false],
    selected: _cash,
    labelOf: (cash) => cash ? SalesStrings.cash : SalesStrings.bank,
    onSelected: (cash) => setState(() => _cash = cash),
  );

  Widget _cashShift(Invoice order) => Row(
    spacing: BaseSpacing.space10,
    children: [
      const Icon(Icons.wallet_outlined, color: BaseColor.posGreen),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ManagerInvoiceStrings.cashShift(_shift),
              style: BaseTextStyles.itemTitle,
            ),
            Text(
              ManagerInvoiceStrings.openBy(managerName()),
              style: BaseTextStyles.caption,
            ),
          ],
        ),
      ),
      Text(
        ManagerInvoiceStrings.paidOut(saleMoney(order.total)),
        style: BaseTextStyles.itemTitle.copyWith(color: BaseColor.posGreen),
      ),
    ],
  );

  Widget _reason(Invoice order) => ManagerProductCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space8,
      children: [
        if (_cash) _cashShift(order),
        const Text(
          ManagerInvoiceStrings.refundReason,
          style: BaseTextStyles.caption,
        ),
        TextField(
          controller: _note,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: InvoiceStrings.note,
            border: OutlineInputBorder(),
          ),
        ),
      ],
    ),
  );

  Widget _confirmButton(Invoice order) {
    final note = _note.text.trim();
    final amount = saleMoney(order.total);
    return ManagerCautionButton(
      label: _cash
          ? ManagerInvoiceStrings.confirmRefund(amount)
          : ManagerInvoiceStrings.recordRefund(amount),
      onPressed: note.length < 3
          ? null
          : () => Navigator.pop<RefundRequest>(context, (
              note: _note.text,
              cash: _cash,
              shift: _shift,
            )),
    );
  }
}
