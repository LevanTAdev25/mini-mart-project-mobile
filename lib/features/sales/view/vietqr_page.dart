import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/features/sales/controller/sales_controller.dart';
import 'package:mini_mart_flutter/features/sales/model/sale.dart';
import 'package:mini_mart_flutter/features/sales/model/vietqr_payment.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';

class VietQrPage extends StatefulWidget {
  const VietQrPage({
    super.key,
    required this.sales,
    required this.qr,
    required this.onPaid,
  });
  final SalesController sales;
  final VietQrPayment qr;
  final ValueChanged<SaleReceipt> onPaid;
  @override
  State<VietQrPage> createState() => _VietQrPageState();
}

class _VietQrPageState extends State<VietQrPage> {
  late final Timer _timer;
  int _retry = 0;
  bool _confirming = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _check();
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_confirming || ModalRoute.of(context)?.isCurrent != true) return;
      setState(() {});
      if (timer.tick % 4 == 0) _check();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _check({bool cancel = false}) async {
    final receipt = await widget.sales.checkQr(cancel: cancel);
    if (mounted && receipt != null) widget.onPaid(receipt);
  }

  Future<void> _cancel() async {
    _confirming = true;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(SalesStrings.qrCancelAsk),
        actions: [
          BaseButton.action(
            role: BaseButtonRole.text,
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(SalesStrings.qrKeep),
          ),
          BaseButton.action(
            role: BaseButtonRole.filled,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(SalesStrings.cancel),
          ),
        ],
      ),
    );
    _confirming = false;
    if (mounted && yes == true) await _check(cancel: true);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => PopScope(
        canPop: !widget.sales.isLoadingOverlay.value,
        child: _page(),
      ),
    );
  }

  Widget _page() {
    final qr = widget.qr.data;
    final remaining = qr.expiresAt.difference(DateTime.now());
    return saleLayout(
      context,
      title: SalesStrings.qrTitle,
      subtitle: qr.code,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: salePanel(
          Column(
            spacing: 14,
            children: [
              Text(saleMoney(qr.bankAmount), style: posBold(24, BaseColor.pos)),
              if (!remaining.isNegative)
                Image.network(
                  qr.url,
                  key: ValueKey(_retry),
                  height: 270,
                  errorBuilder: (_, _, _) =>
                      const Center(child: Text(SalesStrings.qrError)),
                ),
              Text(
                remaining.isNegative
                    ? SalesStrings.qrExpired
                    : '${SalesStrings.qrExpires} ${remaining.inMinutes}:${(remaining.inSeconds % 60).toString().padLeft(2, '0')}',
              ),
              saleRow(SalesStrings.qrCode, qr.paymentCode, strong: true),
              const Text(SalesStrings.qrHint, textAlign: TextAlign.center),
              Obx(_controls),
            ],
          ),
        ),
      ),
    );
  }

  Widget _controls() {
    final busy = widget.sales.isLoadingOverlay.value;
    final error = widget.sales.checkoutError.value;
    return Column(
      spacing: 12,
      children: [
        if (error != null)
          Text(error, style: posText(12, color: BaseColor.pos)),
        if (busy) const LinearProgressIndicator(),
        saleAction(
          SalesStrings.qrReload,
          busy
              ? null
              : () {
                  setState(() => _retry++);
                  _check();
                },
        ),
        saleAction(SalesStrings.cancel, busy ? null : _cancel, secondary: true),
      ],
    );
  }
}
