import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/dialog/base_surface_dialog.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/base/widget/base_bar_chart.dart';
import 'package:mini_mart_flutter/base/widget/base_donut_chart.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/manager_invoice_strings.dart';
import 'package:mini_mart_flutter/const/sales_report_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/invoice/invoice_pdf.dart';
import 'package:mini_mart_flutter/features/invoice/view/manager_invoice_layout.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import '../controller/sales_report_controller.dart';
import '../model/report_period.dart';
import '../model/sales_report.dart';

part 'report_widgets.dart';
part 'report_business_tab.dart';
part 'report_product_tab.dart';
part 'report_inventory_tab.dart';
part 'sales_report_export_sheet.dart';

const _bold = BaseTextStyles.itemTitle;
const _muted = BaseTextStyles.caption;
const _gap = SizedBox(height: BaseSpacing.space12);

class SalesReportPage extends BaseGetWidget<SalesReportController> {
  const SalesReportPage({
    super.key,
    this.tabController,
    this.onBack,
    this.onCheckStock,
  });

  final SalesReportController? tabController;
  final VoidCallback? onBack;
  final VoidCallback? onCheckStock;

  @override
  SalesReportController get controller => tabController ?? super.controller;

  @override
  RefreshCallback? get networkRefresh => controller.refreshTab;

  @override
  bool get networkBusy => controller.tabLoading;

  @override
  Widget buildWidgets() => Builder(
    builder: (context) => ManagerPageLayout(
      title: ReportStrings.title,
      onBack: onBack,
      trailing: InvoicePdf.supported ? Obx(() => _export(context)) : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Obx(_tabs),
          ),
          Expanded(child: Obx(_body)),
        ],
      ),
    ),
  );

  Widget _export(BuildContext context) {
    if (controller.tab.value != ReportTab.business) {
      return const SizedBox.shrink();
    }
    return ManagerSecondaryButton(
      icon: Icons.file_download_outlined,
      label: ManagerInvoiceStrings.exportShort,
      onPressed: () => _showExportSheet(context, controller),
    );
  }

  Widget _tabs() => ManagerUnderlineTabs<ReportTab>(
    values: ReportTab.values,
    selected: controller.tab.value,
    labelOf: (tab) => switch (tab) {
      ReportTab.business => ReportStrings.business,
      ReportTab.product => ReportStrings.productTab,
      ReportTab.inventory => ReportStrings.inventoryTab,
    },
    onSelected: controller.selectTab,
  );

  Widget _body() => switch (controller.tab.value) {
    ReportTab.business => _BusinessTab(controller),
    ReportTab.product => _ProductTab(controller),
    ReportTab.inventory => _InventoryTab(controller, _checkStock),
  };

  void _checkStock() {
    final open = onCheckStock;
    if (open != null) return open();
    Get.toNamed<void>(AppPages.inventory);
  }
}
