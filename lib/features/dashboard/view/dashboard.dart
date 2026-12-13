import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/theme/app_theme.dart';
import 'package:mini_mart_flutter/features/dashboard/controller/dashboard_controller.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

const _heroColor = Color(0xFF2D1949);
const _lavender = Color(0xFFECE1FC);
const _lime = Color(0xFFE5F5C5);
const _peach = Color(0xFFFFE7D6);
const _pink = Color(0xFFFFE2EA);

class DashboardPage extends GetView<DashboardController> {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final access = controller.access;
    return BaseWidget(
      appBar: BaseAppBar(
        title: StringValue.splashTitle,
        backgroundColor: AppTheme.canvas,
      ),
      backgroundColor: AppTheme.canvas,
      footer: _buildFooter(context, access.tabs),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildGreeting(context),
                if (access != DashboardAccess.unknown) ...[
                  const SizedBox(height: 16),
                  _buildHero(context),
                  const SizedBox(height: 16),
                  Text(
                    StringValue.dashboardShortcuts,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildShortcuts(context, access.shortcuts),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGreeting(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          StringValue.dashboardWorkspace,
          style: text.labelSmall?.copyWith(
            color: AppTheme.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          StringValue.dashboardGreeting,
          style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text(
          StringValue.dashboardPrompt,
          style: text.bodyMedium?.copyWith(color: AppTheme.muted),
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
        const gap = 10.0;
        final twoColumns =
            constraints.maxWidth >= 260 &&
            MediaQuery.textScalerOf(context).scale(14) <= 21;
        final width = twoColumns
            ? (constraints.maxWidth - gap) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: gap,
          runSpacing: 14,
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

  Widget _buildFooter(BuildContext context, List<DashboardDestination> tabs) {
    return Material(
      color: const Color(0xFFFDFCFD),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Row(
              children: [
                for (final tab in tabs)
                  Expanded(
                    child: _DashboardTab(
                      destination: tab,
                      onTap: () => _open(context, tab),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, DashboardDestination destination) {
    if (destination == DashboardDestination.overview) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text(StringValue.dashboardUnavailable)),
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _heroColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showMascot =
              constraints.maxWidth >= 225 &&
              MediaQuery.textScalerOf(context).scale(14) <= 21;
          return Row(
            children: [
              Expanded(child: _buildCopy(context)),
              if (showMascot) ...[
                const SizedBox(width: 12),
                _buildMascot(constraints.maxWidth * 0.40),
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
          const SizedBox(height: 8),
        ],
        Text(
          title,
          style: text.titleLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(description, style: text.bodySmall?.copyWith(color: _lavender)),
        if (actionLabel case final label?) ...[
          const SizedBox(height: 4),
          _buildAction(label),
        ],
      ],
    );
  }

  Widget _buildBadge(String status, TextTheme text) {
    return DecoratedBox(
      decoration: const ShapeDecoration(color: _lime, shape: StadiumBorder()),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          status,
          style: text.labelSmall?.copyWith(
            color: _heroColor,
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
        backgroundColor: Colors.white,
        foregroundColor: _heroColor,
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label)),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward_rounded, size: 16),
        ],
      ),
    );
  }

  Widget _buildMascot(double width) {
    return Container(
      width: width.clamp(0.0, 168.0).toDouble(),
      height: 118,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE6D6FD),
        borderRadius: BorderRadius.circular(18),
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
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, size: 22, color: AppTheme.ink),
                  const Icon(Icons.north_east_rounded, size: 13),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: text.bodySmall?.copyWith(color: AppTheme.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  const _DashboardTab({required this.destination, required this.onTap});

  final DashboardDestination destination;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (label, _, icon) = destination.presentation;
    final selected = destination == DashboardDestination.overview;
    final color = selected ? AppTheme.primary : AppTheme.muted;
    return Semantics(
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: selected ? _lavender : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(icon, color: color, size: 17),
                ),
              ),
              const SizedBox(height: 2),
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
    DashboardDestination.accounts => (
      StringValue.dashboardAccounts,
      StringValue.dashboardAccountsDescription,
      Icons.person_add_alt_outlined,
    ),
  };

  Color get cardColor => switch (this) {
    DashboardDestination.catalog => _lime,
    DashboardDestination.inventoryImport => _peach,
    DashboardDestination.shifts || DashboardDestination.accounts => _pink,
    DashboardDestination.overview ||
    DashboardDestination.sales ||
    DashboardDestination.reports => _lavender,
  };
}
