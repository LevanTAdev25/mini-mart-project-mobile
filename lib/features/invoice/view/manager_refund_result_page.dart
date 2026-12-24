import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/manager_invoice_strings.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/invoice/view/manager_invoice_layout.dart';
import 'package:mini_mart_flutter/features/invoice/view/manager_refund_page.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart'
    show saleMoney;
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_widgets.dart';

Future<void> showRefundResult(
  NavigatorState navigator,
  Invoice order,
  RefundRequest request,
) => navigator.push<void>(
  MaterialPageRoute(
    builder: (_) => _RefundResultPage(order, request, DateTime.now()),
  ),
);

/// What was returned, from which drawer and by whom.
class _RefundResultPage extends StatelessWidget {
  const _RefundResultPage(this.order, this.request, this.at);

  final Invoice order;
  final RefundRequest request;
  final DateTime at;

  @override
  Widget build(BuildContext context) => ManagerPageLayout(
    title: ManagerInvoiceStrings.resultTitle,
    body: ListView(
      padding: managerListPadding(context),
      children: [
        ManagerResultHero(
          icon: Icons.check_circle_outline,
          heading: ManagerInvoiceStrings.refundedOrder(order.code),
          amount: saleMoney(order.total),
          caption: ManagerInvoiceStrings.restocked,
        ),
        const SizedBox(height: BaseSpacing.space12),
        _details(),
        const SizedBox(height: BaseSpacing.space12),
        ManagerPrimaryButton(
          label: ManagerInvoiceStrings.invoiceList,
          onPressed: () => Navigator.of(context).popUntil(
            (route) =>
                route.settings.name == AppPages.invoices || route.isFirst,
          ),
        ),
        const SizedBox(height: BaseSpacing.space12),
        ManagerSecondaryButton(
          muted: true,
          label: ManagerInvoiceStrings.toOverview,
          onPressed: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
        ),
      ],
    ),
  );

  Widget _details() => ManagerProductCard(
    child: Column(
      spacing: BaseSpacing.space8,
      children: [
        ManagerInfoRow(
          ManagerInvoiceStrings.method,
          InvoiceStrings.method(request.cash ? 'CASH' : 'BANK'),
        ),
        ManagerInfoRow(ManagerInvoiceStrings.drawer, _drawer()),
        ManagerInfoRow(ManagerInvoiceStrings.performer, managerName()),
        ManagerInfoRow(
          ManagerInvoiceStrings.performedAt,
          InvoiceStrings.time(at),
        ),
      ],
    ),
  );

  String _drawer() {
    if (!request.cash) return ManagerInvoiceStrings.noDrawer;
    final shift = request.shift;
    return shift == null
        ? ManagerInvoiceStrings.openShift
        : ManagerInvoiceStrings.shiftName(shift);
  }
}
