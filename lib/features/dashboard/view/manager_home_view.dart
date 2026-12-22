import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/appbar/base_account_menu.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/manager_home_strings.dart';
import 'package:mini_mart_flutter/const/manager_home_text_styles.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/dashboard/controller/dashboard_controller.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/features/dashboard/model/manager_home_summary.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_widgets.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class ManagerHomeView extends GetView<DashboardController> {
  const ManagerHomeView({
    super.key,
    required this.onOpenDestination,
    required this.onOpenApproval,
  });

  final ValueChanged<DashboardDestination> onOpenDestination;
  final VoidCallback onOpenApproval;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: BaseColor.transparent,
        systemNavigationBarColor: BaseColor.transparent,
        systemNavigationBarDividerColor: BaseColor.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: BaseWidget(
        safeTop: false,
        safeBottom: false,
        backgroundColor: BaseColor.tetCanvas,
        body: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                StringIcon.managerBgTet,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
            Positioned.fill(
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(
                  context,
                ).copyWith(overscroll: false),
                child: _buildScrollBody(context),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ManagerBottomNav(
                onSelect: onOpenDestination,
                onScan: () => onOpenDestination(DashboardDestination.sales),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScrollBody(BuildContext context) {
    return RefreshIndicator(
      color: BaseColor.tetBurgundy,
      edgeOffset: MediaQuery.paddingOf(context).top + 12,
      onRefresh: controller.refreshManagerHome,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + 98,
        ),
        child: Obx(() {
          final summary = controller.managerSummary.value;
          final refreshing = controller.managerRefreshing;
          return Column(
            children: [
              _buildHeaderWithRevenue(context, summary, refreshing: refreshing),
              const SizedBox(height: 12),
              _buildConstrained(
                child: Column(
                  children: [
                    _UrgentCard(
                      summary: summary,
                      refreshing: refreshing,
                      onApproveShift: onOpenApproval,
                      onOpenInventory: () =>
                          onOpenDestination(DashboardDestination.inventory),
                    ),
                    const SizedBox(height: 12),
                    ManagerOperationsCard(items: _operationItems()),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildHeaderWithRevenue(
    BuildContext context,
    ManagerHomeSummary summary, {
    required bool refreshing,
  }) {
    return Stack(
      children: [
        _ManagerHeroHeader(
          summary: summary,
          onBellTap: () => _showNotifications(context, summary),
        ),
        Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 68),
          child: _buildConstrained(
            child: _TodayRevenueCard(
              metrics: summary.metrics,
              refreshing: refreshing,
              onOpenReport: () =>
                  onOpenDestination(DashboardDestination.reports),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildConstrained({required Widget child}) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: BaseSize.contentMaxWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: child,
        ),
      ),
    );
  }

  List<ManagerOpItem> _operationItems() => [
    (
      label: ManagerHomeStrings.opMyShift,
      icon: StringIcon.icClock,
      onTap: () => onOpenDestination(DashboardDestination.shifts),
    ),
    (
      label: ManagerHomeStrings.opShiftManagement,
      icon: StringIcon.icClipboardCheck,
      onTap: onOpenApproval,
    ),
    (
      label: ManagerHomeStrings.opInvoices,
      icon: StringIcon.icReceipt,
      onTap: () => onOpenDestination(DashboardDestination.invoices),
    ),
    (
      label: ManagerHomeStrings.opStaff,
      icon: StringIcon.icUsers,
      onTap: () => onOpenDestination(DashboardDestination.accounts),
    ),
    (
      label: ManagerHomeStrings.opImport,
      icon: StringIcon.icTruck,
      onTap: () => onOpenDestination(DashboardDestination.inventoryImport),
    ),
    (
      label: ManagerHomeStrings.opStocktake,
      icon: StringIcon.icSliders,
      onTap: () => onOpenDestination(DashboardDestination.inventory),
    ),
    (
      label: ManagerHomeStrings.opProducts,
      icon: StringIcon.icGrid,
      onTap: () => onOpenDestination(DashboardDestination.catalog),
    ),
    (
      label: ManagerHomeStrings.opMovements,
      icon: StringIcon.icRotateCcw,
      onTap: () => onOpenDestination(DashboardDestination.inventory),
    ),
  ];

  void _showNotifications(BuildContext context, ManagerHomeSummary summary) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: BaseColor.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _NotificationsSheet(
        summary: summary,
        onApproveShift: () {
          Navigator.of(context).pop();
          onOpenApproval();
        },
        onOpenInventory: () {
          Navigator.of(context).pop();
          onOpenDestination(DashboardDestination.inventory);
        },
      ),
    );
  }
}

class _ManagerHeroHeader extends StatelessWidget {
  const _ManagerHeroHeader({required this.summary, required this.onBellTap});

  final ManagerHomeSummary summary;
  final VoidCallback onBellTap;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Container(
        height: topPad + 194,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-0.2, -1),
            end: Alignment(0.3, 1),
            colors: [
              BaseColor.tetHeroStart,
              BaseColor.tetHeroMid,
              BaseColor.tetHeroEnd,
            ],
            stops: [0.08, 0.5, 0.88],
          ),
        ),
        child: Stack(
          children: [
            _buildGlow(right: -90, top: -90, size: 260, opacity: 0.08),
            _buildGlow(right: -50, top: -50, size: 180, opacity: 0.07),
            _buildGlow(left: -60, bottom: -100, size: 240, opacity: 0.08),
            Positioned(
              right: 8,
              top: topPad - 12,
              child: SvgPicture.asset(
                StringIcon.managerDecoTet,
                width: 152,
                height: 95,
                excludeFromSemantics: true,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, topPad + 8, 20, 0),
              child: _buildGreetingRow(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlow({
    double? left,
    double? right,
    double? top,
    double? bottom,
    required double size,
    required double opacity,
  }) {
    return Positioned(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: BaseColor.white.withValues(alpha: opacity),
        ),
      ),
    );
  }

  Widget _buildGreetingRow() {
    final name = summary.displayName.isEmpty
        ? ManagerHomeStrings.defaultManagerName
        : summary.displayName;
    final initials = summary.initials.isEmpty
        ? ManagerHomeStrings.defaultInitials
        : summary.initials;
    return Row(
      children: [
        _buildAvatar(initials),
        const SizedBox(width: 12),
        Expanded(child: _buildUserIdentity(name)),
        const SizedBox(width: 8),
        _buildBellButton(),
      ],
    );
  }

  Widget _buildAvatar(String initials) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: BaseColor.tetGlassOverlay,
            shape: BoxShape.circle,
            border: Border.all(color: BaseColor.tetGlassBorder, width: 1.5),
          ),
          alignment: Alignment.center,
          child: Text(initials, style: ManagerHomeTextStyles.avatar),
        ),
        const Opacity(opacity: 0, child: BaseAccountMenu()),
      ],
    );
  }

  Widget _buildUserIdentity(String name) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          ManagerHomeStrings.greeting,
          style: ManagerHomeTextStyles.greeting,
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ManagerHomeTextStyles.managerName,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: BaseColor.tetGlassOverlay,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                ManagerHomeStrings.roleBadge,
                style: ManagerHomeTextStyles.roleBadge,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBellButton() {
    return Tooltip(
      message: ManagerHomeStrings.notificationsTooltip,
      child: InkWell(
        onTap: onBellTap,
        borderRadius: BorderRadius.circular(19),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: BaseColor.tetGlassOverlay,
                borderRadius: BorderRadius.circular(19),
              ),
              alignment: Alignment.center,
              child: const ManagerSvgIcon(
                StringIcon.icBell,
                size: 19,
                color: BaseColor.white,
              ),
            ),
            if (summary.urgentCount > 0)
              Positioned(
                right: 2,
                top: 2,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: BaseColor.tetGoldFabBorder,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: BaseColor.tetHeroStart,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TodayRevenueCard extends StatelessWidget {
  const _TodayRevenueCard({
    required this.metrics,
    required this.onOpenReport,
    required this.refreshing,
  });

  final ManagerTodayMetrics metrics;
  final VoidCallback onOpenReport;
  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    final content = _buildContent();
    return Container(
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: BaseColor.tetCardShadow,
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: InkWell(
        onTap: refreshing ? null : onOpenReport,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: refreshing
              ? BaseSkeleton(placeholder: _buildPlaceholder(), child: content)
              : content,
        ),
      ),
    );
  }

  Widget _buildContent() {
    final revenue = ManagerHomeStrings.money(ShiftCash.format(metrics.revenue));
    final profit = metrics.grossProfit == null
        ? ManagerHomeStrings.missingValue
        : ManagerHomeStrings.money(ShiftCash.format(metrics.grossProfit!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTopRow(revenue),
        const SizedBox(height: 10),
        const Divider(height: 1, color: BaseColor.tetGoldBorder),
        const SizedBox(height: 10),
        _buildMetricsRow(profit),
      ],
    );
  }

  Widget _buildPlaceholder() {
    return Column(
      children: [
        Expanded(
          flex: 3,
          child: Row(
            children: [
              Expanded(child: _skeletonTextPair(0.65, 0.86, valueHeight: 24)),
              const SizedBox(width: 12),
              BaseSkeleton.block(width: 44, height: 12),
            ],
          ),
        ),
        const SizedBox(height: 6),
        BaseSkeleton.block(height: 1),
        const SizedBox(height: 6),
        Expanded(
          flex: 2,
          child: Row(
            children: [
              Expanded(flex: 5, child: _skeletonTextPair(0.7, 0.48)),
              const SizedBox(width: 24),
              Expanded(flex: 7, child: _skeletonTextPair(0.6, 0.68)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTopRow(String revenue) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                ManagerHomeStrings.todayRevenue,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ManagerHomeTextStyles.revenueLabel,
              ),
              const SizedBox(height: 2),
              Text(
                revenue,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ManagerHomeTextStyles.revenue,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              ManagerHomeStrings.viewReport,
              style: ManagerHomeTextStyles.reportAction,
            ),
            const SizedBox(width: 2),
            const ManagerSvgIcon(
              StringIcon.icChevronRight,
              size: 16,
              color: BaseColor.tetCrimsonText,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricsRow(String profit) {
    return IntrinsicHeight(
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: _MetricColumn(
              label: ManagerHomeStrings.completedOrders,
              value: ManagerHomeStrings.ordersCount(metrics.orders),
            ),
          ),
          const VerticalDivider(
            width: 24,
            thickness: 1,
            color: BaseColor.tetGoldBorder,
          ),
          Expanded(
            flex: 7,
            child: _MetricColumn(
              label: ManagerHomeStrings.grossProfit,
              value: profit,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: ManagerHomeTextStyles.metricLabel),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ManagerHomeTextStyles.metricValue,
        ),
      ],
    );
  }
}

class _UrgentCard extends StatelessWidget {
  const _UrgentCard({
    required this.summary,
    required this.onApproveShift,
    required this.onOpenInventory,
    this.refreshing = false,
  });

  final ManagerHomeSummary summary;
  final VoidCallback onApproveShift;
  final VoidCallback onOpenInventory;
  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    final rows = _buildAlertRows();
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        const SizedBox(height: 4),
        if (rows.isEmpty) _buildEmpty() else ...rows,
      ],
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BaseColor.tetGoldBorder),
      ),
      child: refreshing
          ? BaseSkeleton(placeholder: _buildPlaceholder(), child: content)
          : content,
    );
  }

  Widget _buildPlaceholder() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: 0.56,
                child: BaseSkeleton.block(height: 15),
              ),
            ),
            const SizedBox(width: 8),
            BaseSkeleton.block(width: 44, height: 22, radius: 8),
          ],
        ),
        const SizedBox(height: 6),
        if (summary.urgentCount == 0)
          Expanded(child: Align(child: _skeletonTextPair(0.64, 0.42))),
        for (var index = 0; index < summary.urgentCount; index++) ...[
          if (index > 0) BaseSkeleton.block(height: 1),
          Expanded(child: _buildPlaceholderRow()),
        ],
      ],
    );
  }

  Widget _buildPlaceholderRow() {
    return Row(
      children: [
        BaseSkeleton.block(width: 36, height: 36, radius: 12),
        const SizedBox(width: 10),
        Expanded(child: _skeletonTextPair(0.76, 0.57)),
        const SizedBox(width: 8),
        BaseSkeleton.block(width: 12, height: 12),
      ],
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            ManagerHomeStrings.urgentTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ManagerHomeTextStyles.sectionTitle,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: BaseColor.tetCreamSurface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            ManagerHomeStrings.urgentCount(summary.urgentCount),
            style: ManagerHomeTextStyles.urgentCount,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildAlertRows() {
    final items = <Widget>[
      if (summary.pendingShift case final shift?) _buildShiftRow(shift),
      if (summary.expiring case final exp? when exp.count > 0)
        _UrgentItemRow(
          icon: StringIcon.icClock,
          iconColor: BaseColor.tetAmberIcon,
          iconBg: BaseColor.tetSoftAmberBg,
          title: ManagerHomeStrings.expiringTitle(exp.count),
          subtitle: ManagerHomeStrings.expiringSubtitle(exp.nearestDays),
          onTap: onOpenInventory,
        ),
      if (summary.lowStock case final low? when low.count > 0)
        _UrgentItemRow(
          icon: StringIcon.icPackage,
          iconColor: BaseColor.tetCrimsonText,
          iconBg: BaseColor.tetCreamSurface,
          title: ManagerHomeStrings.lowStockTitle(low.count),
          subtitle: ManagerHomeStrings.lowStockSubtitle(
            low.productName,
            low.qty,
            low.unit,
          ),
          onTap: onOpenInventory,
        ),
    ];
    final separated = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) {
        separated.add(const Divider(height: 1, color: BaseColor.tetGoldBorder));
      }
      separated.add(items[i]);
    }
    return separated;
  }

  Widget _buildShiftRow(PendingShift shift) {
    final cashier = shift.cashierUsername?.trim();
    final label = cashier == null || cashier.isEmpty
        ? StringValue.shiftUnknownCashier
        : cashier;
    final absAmount = ShiftCash.format(shift.cash.variance.abs());
    return _UrgentItemRow(
      icon: StringIcon.icWallet,
      iconColor: BaseColor.tetRedIcon,
      iconBg: BaseColor.tetSoftRedBg,
      titleStyle: ManagerHomeTextStyles.pendingShiftTitle,
      title: ManagerHomeStrings.pendingShiftTitle(
        shift.id,
        shift.cash.variance,
        absAmount,
      ),
      subtitle: ManagerHomeStrings.pendingShiftSubtitle(label),
      trailing: _ReconcileButton(onTap: onApproveShift),
      onTap: onApproveShift,
    );
  }

  Widget _buildEmpty() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 14),
      child: Text(
        ManagerHomeStrings.urgentEmpty,
        style: ManagerHomeTextStyles.emptyMessage,
      ),
    );
  }
}

Widget _skeletonTextPair(
  double labelWidth,
  double valueWidth, {
  double valueHeight = 13,
}) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FractionallySizedBox(
        widthFactor: labelWidth,
        child: BaseSkeleton.block(height: 10),
      ),
      const SizedBox(height: 6),
      FractionallySizedBox(
        widthFactor: valueWidth,
        child: BaseSkeleton.block(height: valueHeight),
      ),
    ],
  );
}

class _UrgentItemRow extends StatelessWidget {
  const _UrgentItemRow({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
    this.titleStyle = ManagerHomeTextStyles.urgentItemTitle,
  });

  final String icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final TextStyle titleStyle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: ManagerSvgIcon(icon, size: 21, color: iconColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ManagerHomeTextStyles.urgentItemSubtitle,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                const ManagerSvgIcon(
                  StringIcon.icChevronRight,
                  size: 20,
                  color: BaseColor.tetNavMuted,
                ),
          ],
        ),
      ),
    );
  }
}

class _ReconcileButton extends StatelessWidget {
  const _ReconcileButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: BaseColor.tetGoldButtonBorder, width: 0.75),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              BaseColor.tetButtonStart,
              BaseColor.tetButtonMid,
              BaseColor.tetButtonEnd,
            ],
          ),
        ),
        alignment: Alignment.center,
        child: const Text(
          ManagerHomeStrings.reconcileAction,
          style: ManagerHomeTextStyles.reconcileAction,
        ),
      ),
    );
  }
}

class _NotificationsSheet extends StatelessWidget {
  const _NotificationsSheet({
    required this.summary,
    required this.onApproveShift,
    required this.onOpenInventory,
  });

  final ManagerHomeSummary summary;
  final VoidCallback onApproveShift;
  final VoidCallback onOpenInventory;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: BaseColor.tetDivider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              ManagerHomeStrings.notificationsTitle,
              style: ManagerHomeTextStyles.notificationsTitle,
            ),
            const SizedBox(height: 12),
            if (summary.urgentCount == 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  ManagerHomeStrings.notificationsEmpty,
                  style: ManagerHomeTextStyles.emptyMessage,
                ),
              )
            else
              _UrgentCard(
                summary: summary,
                onApproveShift: onApproveShift,
                onOpenInventory: onOpenInventory,
              ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(ManagerHomeStrings.close),
            ),
          ],
        ),
      ),
    );
  }
}
