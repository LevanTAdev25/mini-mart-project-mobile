import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/navigation/base_bottom_navigation.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';
import 'package:mini_mart_flutter/features/dashboard/controller/dashboard_controller.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_view.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class DashboardPage extends GetView<DashboardController> {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final access = controller.access;
    if (access == DashboardAccess.manager) {
      return ManagerHomeView(
        onOpenDestination: (destination) => _open(context, destination),
        onOpenApproval: _openApproval,
      );
    }
    return BaseWidget(
      appBar: BaseAppBar(title: StringValue.splashTitle),
      backgroundColor: BaseColor.canvas,
      footer: DashboardNavigation(
        tabs: access.tabs,
        selected: DashboardDestination.overview,
        onSelected: (destination) => _open(context, destination),
      ),
      body: SingleChildScrollView(
        padding: BaseSpacing.dashboardBody,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: BaseSize.contentMaxWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildGreeting(context),
                if (access != DashboardAccess.unknown)
                  ..._buildTools(context, access),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildTools(BuildContext context, DashboardAccess access) {
    return [
      const SizedBox(height: BaseSpacing.space16),
      _buildHero(context),
      if (access.canSupervise) ...[
        const SizedBox(height: BaseSpacing.space12),
        _buildApprovalShortcut(),
      ],
      const SizedBox(height: BaseSpacing.space16),
      Text(
        StringValue.dashboardShortcuts,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: BaseSpacing.space12),
      _buildShortcuts(context, access.shortcuts),
    ];
  }

  Widget _buildGreeting(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          StringValue.dashboardWorkspace,
          style: text.labelSmall?.copyWith(
            color: BaseColor.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: BaseSpacing.space4),
        Text(
          StringValue.dashboardGreeting,
          style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: BaseSpacing.space4),
        Text(
          StringValue.dashboardPrompt,
          style: text.bodyMedium?.copyWith(color: BaseColor.muted),
        ),
      ],
    );
  }

  Widget _buildHero(BuildContext context) {
    if (controller.access == DashboardAccess.admin) {
      return _DashboardHero(
        title: StringValue.dashboardReportCard,
        description: StringValue.dashboardReportsDescription,
        actionLabel: StringValue.dashboardViewReport,
        onAction: () => _open(context, DashboardDestination.reports),
      );
    }
    return Obx(() => _buildShiftHero(context, controller.shiftStatus));
  }

  Widget _buildApprovalShortcut() {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: BaseColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BaseSize.radius13),
        side: const BorderSide(color: BaseColor.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const Icon(
          Icons.fact_check_outlined,
          color: BaseColor.primary,
        ),
        title: const Text(StringValue.shiftPendingTitle),
        subtitle: const Text(StringValue.shiftApprovalShortcut),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: BaseColor.primary,
        ),
        onTap: () {
          if (Get.find<SessionGuard>().allowAction()) {
            Get.toNamed<void>(AppPages.shiftApproval);
          }
        },
      ),
    );
  }

  Widget _buildShiftHero(BuildContext context, DashboardShiftStatus status) {
    final (badge, description, label, action) = switch (status) {
      DashboardShiftStatus.loading => (
        null,
        StringValue.dashboardShiftLoading,
        null,
        null,
      ),
      DashboardShiftStatus.closed => (
        StringValue.dashboardShiftClosed,
        StringValue.dashboardShiftClosedDescription,
        StringValue.dashboardOpenShift,
        () => _open(context, DashboardDestination.shifts),
      ),
      DashboardShiftStatus.open => (
        StringValue.dashboardShiftOpen,
        StringValue.dashboardShiftOpenDescription,
        StringValue.dashboardResumeSales,
        () => _open(context, DashboardDestination.sales),
      ),
      DashboardShiftStatus.error => (
        null,
        controller.shiftError,
        StringValue.dashboardRetry,
        controller.loadShift,
      ),
    };
    return _DashboardHero(
      title: StringValue.dashboardShiftCard,
      description: description,
      badge: badge,
      actionLabel: label,
      onAction: action,
    );
  }

  Widget _buildShortcuts(
    BuildContext context,
    List<DashboardDestination> shortcuts,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns =
            constraints.maxWidth >= BaseSize.dashboardShortcutColumnsMinWidth &&
            MediaQuery.textScalerOf(
                  context,
                ).scale(BaseSize.dashboardReferenceFontSize) <=
                BaseSize.dashboardMaxScaledFontSize;
        final width = twoColumns
            ? (constraints.maxWidth - BaseSpacing.space10) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: BaseSpacing.space10,
          runSpacing: BaseSpacing.space14,
          children: [
            for (final destination in shortcuts)
              SizedBox(
                width: width,
                child: _ShortcutCard(
                  destination: destination,
                  onTap: () => _open(context, destination),
                ),
              ),
          ],
        );
      },
    );
  }

  void _open(BuildContext context, DashboardDestination destination) {
    if (!Get.find<SessionGuard>().allowAction()) return;
    final access = controller.access;
    if (destination == DashboardDestination.overview) return;
    if (destination == DashboardDestination.sales && access.canSell) {
      _openSales();
      return;
    }
    if (destination == DashboardDestination.shifts && access.canManageShifts) {
      _openShifts();
      return;
    }
    if (destination == DashboardDestination.inventoryImport &&
        access.canManageProducts) {
      _openImport(context);
      return;
    }
    final route = switch (destination) {
      DashboardDestination.catalog => AppPages.catalog,
      DashboardDestination.invoices => AppPages.invoices,
      DashboardDestination.inventory when access.canSupervise =>
        AppPages.inventory,
      DashboardDestination.reports when access.canSupervise =>
        AppPages.salesReport,
      DashboardDestination.accounts when access == DashboardAccess.admin =>
        AppPages.employeeAccount,
      _ => null,
    };
    if (route == null) return _unavailable(context);
    Get.toNamed<void>(route);
  }

  void _unavailable(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text(StringValue.dashboardUnavailable)),
      );
  }

  Future<void> _openShifts() async {
    final dashboard = controller;
    await Get.toNamed<void>(AppPages.shifts);
    if (!dashboard.isClosed) await dashboard.loadShift();
  }

  Future<void> _openApproval() async {
    if (!Get.find<SessionGuard>().allowAction()) return;
    final dashboard = controller;
    await Get.toNamed<void>(AppPages.shiftApproval);
    if (!dashboard.isClosed && dashboard.access == DashboardAccess.manager) {
      await dashboard.loadManagerHome();
    }
  }

  Future<void> _openImport(BuildContext context) async {
    final batchId = await Get.toNamed(AppPages.inventoryImport);
    if (!context.mounted || batchId is! int) return;
    showProductMessage(context, '${ProductStrings.imported} #$batchId');
  }

  Future<void> _openSales() async {
    final dashboard = controller;
    await Get.toNamed<void>(AppPages.sales);
    if (!dashboard.isClosed) await dashboard.loadShift();
  }
}

class DashboardNavigation extends StatelessWidget {
  const DashboardNavigation({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelected,
  });

  final List<DashboardDestination> tabs;
  final DashboardDestination selected;
  final ValueChanged<DashboardDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BaseColor.surface,
      child: BaseBottomNavigation(
        child: Row(
          children: [
            for (final tab in tabs)
              Expanded(
                child: _DashboardTab(
                  destination: tab,
                  selected: tab == selected,
                  onTap: () => onSelected(tab),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.title,
    required this.description,
    this.badge,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String description;
  final String? badge;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(BaseSpacing.space18),
      decoration: BoxDecoration(
        color: BaseColor.deepPurple,
        borderRadius: BorderRadius.circular(BaseSize.radius24),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showMascot =
              constraints.maxWidth >=
                  BaseSize.dashboardMascotMinAvailableWidth &&
              MediaQuery.textScalerOf(
                    context,
                  ).scale(BaseSize.dashboardReferenceFontSize) <=
                  BaseSize.dashboardMaxScaledFontSize;
          return Row(
            children: [
              Expanded(child: _buildCopy(context)),
              if (showMascot) ...[
                const SizedBox(width: BaseSpacing.space12),
                _buildMascot(
                  constraints.maxWidth * BaseSize.dashboardMascotWidthFraction,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildCopy(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (badge case final status?) ...[
          _buildBadge(status, text),
          const SizedBox(height: BaseSpacing.space8),
        ],
        Text(
          title,
          style: text.titleLarge?.copyWith(
            color: BaseColor.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: BaseSpacing.space6),
        Text(
          description,
          style: text.bodySmall?.copyWith(color: BaseColor.lavender),
        ),
        if (actionLabel case final label?) ...[
          const SizedBox(height: BaseSpacing.space4),
          _buildAction(label),
        ],
      ],
    );
  }

  Widget _buildBadge(String status, TextTheme text) {
    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: BaseColor.lime,
        shape: StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: BaseSpacing.space10,
          vertical: BaseSpacing.space4,
        ),
        child: Text(
          status,
          style: text.labelSmall?.copyWith(
            color: BaseColor.deepPurple,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _buildAction(String label) {
    return FilledButton(
      onPressed: onAction,
      style: FilledButton.styleFrom(
        backgroundColor: BaseColor.white,
        foregroundColor: BaseColor.deepPurple,
        minimumSize: const Size(0, BaseSize.dashboardActionHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: BaseSpacing.space10,
          vertical: BaseSpacing.space6,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label)),
          const SizedBox(width: BaseSpacing.space8),
          const Icon(Icons.arrow_forward_rounded, size: BaseSize.icon16),
        ],
      ),
    );
  }

  Widget _buildMascot(double width) {
    return Container(
      width: width.clamp(0.0, BaseSize.dashboardMascotMaxWidth).toDouble(),
      height: BaseSize.dashboardMascotHeight,
      padding: const EdgeInsets.all(BaseSpacing.space16),
      decoration: BoxDecoration(
        color: BaseColor.lavenderAccent,
        borderRadius: BorderRadius.circular(BaseSize.radius18),
      ),
      child: Image.asset(
        StringIcon.dashboardMascot,
        excludeFromSemantics: true,
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({required this.destination, required this.onTap});

  final DashboardDestination destination;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (label, description, icon) = destination.presentation;
    final text = Theme.of(context).textTheme;
    return Material(
      color: destination.cardColor,
      borderRadius: BorderRadius.circular(BaseSize.radius18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(BaseSpacing.space12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, size: BaseSize.icon22, color: BaseColor.ink),
                  const Icon(Icons.north_east_rounded, size: BaseSize.icon13),
                ],
              ),
              const SizedBox(height: BaseSpacing.space6),
              Text(
                label,
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: BaseSpacing.space2),
              Text(
                description,
                style: text.bodySmall?.copyWith(color: BaseColor.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  const _DashboardTab({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final bool selected;

  final DashboardDestination destination;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (label, _, icon) = destination.presentation;
    final color = selected ? BaseColor.primary : BaseColor.muted;
    return Semantics(
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: BaseSpacing.space4,
            vertical: BaseSpacing.space8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: selected ? BaseColor.lavender : BaseColor.transparent,
                  borderRadius: BorderRadius.circular(BaseSize.radius12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(BaseSpacing.space8),
                  child: Icon(icon, color: color, size: BaseSize.icon17),
                ),
              ),
              const SizedBox(height: BaseSpacing.space2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

extension on DashboardDestination {
  (String, String, IconData) get presentation => switch (this) {
    DashboardDestination.overview => (
      StringValue.dashboardTitle,
      StringValue.empty,
      Icons.home_outlined,
    ),
    DashboardDestination.catalog => (
      StringValue.dashboardCatalog,
      StringValue.dashboardCatalogDescription,
      Icons.inventory_2_outlined,
    ),
    DashboardDestination.sales => (
      StringValue.dashboardSales,
      StringValue.dashboardSalesDescription,
      Icons.shopping_cart_outlined,
    ),
    DashboardDestination.shifts => (
      StringValue.dashboardShifts,
      StringValue.dashboardShiftsDescription,
      Icons.schedule_rounded,
    ),
    DashboardDestination.inventory => (
      StockStrings.title,
      StockStrings.hint,
      Icons.warehouse_outlined,
    ),
    DashboardDestination.inventoryImport => (
      StringValue.dashboardImport,
      StringValue.dashboardImportDescription,
      Icons.move_to_inbox_outlined,
    ),
    DashboardDestination.reports => (
      StringValue.dashboardReports,
      StringValue.dashboardReportsDescription,
      Icons.bar_chart_rounded,
    ),
    DashboardDestination.invoices => (
      InvoiceStrings.title,
      InvoiceStrings.description,
      Icons.receipt_long_outlined,
    ),
    DashboardDestination.accounts => (
      StringValue.dashboardAccounts,
      StringValue.dashboardAccountsDescription,
      Icons.person_add_alt_outlined,
    ),
  };

  Color get cardColor => switch (this) {
    DashboardDestination.invoices ||
    DashboardDestination.catalog => BaseColor.lime,
    DashboardDestination.inventory ||
    DashboardDestination.inventoryImport => BaseColor.peach,
    DashboardDestination.shifts ||
    DashboardDestination.accounts => BaseColor.pink,
    DashboardDestination.overview ||
    DashboardDestination.sales ||
    DashboardDestination.reports => BaseColor.lavender,
  };
}
