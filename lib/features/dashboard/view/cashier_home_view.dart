part of 'dashboard.dart';

const _refreshExtent = 48.0;
const _maxPull = 64.0;

class _CashierScrollPhysics extends BouncingScrollPhysics {
  const _CashierScrollPhysics(this.refreshing, {super.parent});

  final ValueGetter<bool> refreshing;

  @override
  _CashierScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _CashierScrollPhysics(refreshing, parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (offset <= 0 || position.pixels > position.maxScrollExtent) {
      return super.applyPhysicsToUserOffset(position, offset);
    }
    final limit = refreshing() ? _maxPull - _refreshExtent : _maxPull;
    final available = position.pixels - position.minScrollExtent + limit;
    return available.clamp(0.0, offset).toDouble();
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (velocity < 0 && position.pixels <= position.minScrollExtent) {
      return super.createBallisticSimulation(position, 0);
    }
    return super.createBallisticSimulation(position, velocity);
  }
}

class CashierHomeView extends GetView<DashboardController> {
  const CashierHomeView({
    super.key,
    required this.onOpen,
    required this.onScan,
    required this.onHistory,
    required this.onRecentOrders,
    required this.onRefresh,
  });
  final ValueChanged<DashboardDestination> onOpen;
  final VoidCallback onScan;
  final VoidCallback onHistory;
  final VoidCallback onRecentOrders;
  final RefreshCallback onRefresh;

  @override
  Widget build(BuildContext context) => BaseWidget(
    safeTop: false,
    backgroundColor: BaseColor.loginFill,
    body: Stack(
      children: [
        _cashierBackdrop(context),
        SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: _CashierScrollPhysics(
              () => controller.cashierRefreshing,
              parent: const AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              CupertinoSliverRefreshControl(
                refreshIndicatorExtent: _refreshExtent,
                refreshTriggerPullDistance: 56,
                builder: _indicator,
                onRefresh: onRefresh,
              ),
              SliverToBoxAdapter(child: _home()),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _indicator(
    BuildContext context,
    RefreshIndicatorMode mode,
    double pulled,
    double trigger,
    double extent,
  ) {
    if (mode == RefreshIndicatorMode.inactive) return const SizedBox.shrink();
    return Center(
      child: mode == RefreshIndicatorMode.drag
          ? CupertinoActivityIndicator.partiallyRevealed(
              color: BaseColor.white,
              radius: 14,
              progress: (pulled / trigger).clamp(0.0, 1.0),
            )
          : const CupertinoActivityIndicator(
              color: BaseColor.white,
              radius: 14,
            ),
    );
  }

  Widget _home() => BaseContent(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: _homeContent(),
    ),
  );

  Widget _homeContent() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      Obx(_cashierGreeting),
      Obx(() => _buildShiftHero(controller.shiftStatus)),
      _CashierShortcuts(open: onOpen, scan: onScan, history: onHistory),
      Obx(_recentOrders),
    ],
  );

  Widget _recentOrders() {
    if (controller.shiftStatus != DashboardShiftStatus.open) {
      return const SizedBox.shrink();
    }
    return salePanel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: BaseSpacing.space8,
            children: [
              const Expanded(
                child: BaseFitText(
                  CashierStrings.recentOrders,
                  style: BaseTextStyles.sectionTitle,
                ),
              ),
              BaseButton.action(
                role: BaseButtonRole.link,
                onPressed: onRecentOrders,
                child: const Text(CashierStrings.viewAll),
              ),
            ],
          ),
          ..._recentRows(),
        ],
      ),
    );
  }

  List<Widget> _recentRows() {
    if (controller.recentFailed.value) {
      return [
        BaseNotice(
          InvoiceStrings.error,
          retry: controller.loadShift,
          cashier: true,
        ),
      ];
    }
    final orders = controller.recentOrders.value;
    if (orders == null) return [saleSkeleton(rows: 3, height: 46)];
    if (orders.isEmpty) {
      return const [
        BaseEmptyState(
          icon: Icons.receipt_long_outlined,
          title: CashierStrings.noOrders,
          description: CashierStrings.noOrdersHint,
        ),
      ];
    }
    return [for (final order in orders) _recentRow(order)];
  }

  Widget _recentRow(Invoice order) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      spacing: 10,
      children: [
        Container(
          width: 34,
          height: 34,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: BaseColor.orderIcon,
            border: Border.all(color: BaseColor.orderGold),
            borderRadius: BorderRadius.circular(10),
          ),
          child: SvgPicture.asset(StringIcon.icReceipt),
        ),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              BaseFitText(order.code, style: BaseTextStyles.itemTitle),
              Text(
                CashierStrings.recentOrderInfo(order),
                style: BaseTextStyles.caption,
              ),
            ],
          ),
        ),
        Expanded(flex: 2, child: _recentAmount(order)),
      ],
    ),
  );

  Widget _recentAmount(Invoice order) {
    final done = order.status == 'COMPLETED';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 2,
      children: [
        BaseFitText(
          saleMoney(order.total),
          alignment: Alignment.centerRight,
          style: BaseTextStyles.itemTitle,
        ),
        Text(
          done ? InvoiceStrings.done : InvoiceStrings.status(order.status),
          textAlign: TextAlign.right,
          style: BaseTextStyles.caption.copyWith(
            color: done ? BaseColor.posGreen : BaseColor.posMuted,
          ),
        ),
      ],
    );
  }

  Widget _cashierBackdrop(BuildContext context) => Container(
    height: MediaQuery.paddingOf(context).top + 194,
    alignment: Alignment.topRight,
    decoration: const BoxDecoration(
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          BaseColor.tetHeroStart,
          BaseColor.tetHeroMid,
          BaseColor.tetHeroEnd,
        ],
      ),
    ),
    child: SafeArea(
      bottom: false,
      child: SvgPicture.asset(
        StringIcon.managerDecoTet,
        width: 130,
        excludeFromSemantics: true,
      ),
    ),
  );

  Widget _cashierGreeting() => Row(
    spacing: 12,
    children: [
      CircleAvatar(
        backgroundColor: BaseColor.tetGlassOverlay,
        child: BaseFitText(
          controller.cashierInitials,
          alignment: Alignment.center,
          style: BaseTextStyles.itemTitle.copyWith(color: BaseColor.white),
        ),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ManagerHomeStrings.greeting,
              style: BaseTextStyles.caption.copyWith(
                color: BaseColor.tetGreeting,
              ),
            ),
            Text(
              controller.cashierName,
              style: BaseTextStyles.screenTitle.copyWith(
                color: BaseColor.white,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _buildShiftHero(DashboardShiftStatus status) {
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
        () => onOpen(DashboardDestination.shifts),
      ),
      DashboardShiftStatus.open => (
        CashierStrings.activeShift(controller.currentShiftId!),
        null,
        CashierStrings.sellNow,
        () => onOpen(DashboardDestination.sales),
      ),
      DashboardShiftStatus.error => (
        null,
        controller.shiftError,
        StringValue.dashboardRetry,
        controller.loadShift,
      ),
    };
    if (status == DashboardShiftStatus.loading) {
      return salePanel(saleSkeleton(rows: 2, height: 48, icon: false));
    }
    return _shiftCard(status, badge, description, label, action);
  }

  Widget _shiftCard(
    DashboardShiftStatus status,
    String? badge,
    String? description,
    String? label,
    VoidCallback? action,
  ) {
    return salePanel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          _shiftHeading(badge, status == DashboardShiftStatus.open),
          if (description == null)
            ..._cashDetails()
          else
            Text(
              description,
              style: BaseTextStyles.body.copyWith(color: BaseColor.posMuted),
            ),
          if (label != null)
            _shiftActions(label, action, status == DashboardShiftStatus.open),
        ],
      ),
    );
  }

  List<Widget> _cashDetails() {
    final expected = controller.expectedCash;
    final change = controller.cashChange;
    return [
      if (expected == null)
        const Text(CashierStrings.unavailable, style: BaseTextStyles.body)
      else
        BaseFitText(
          CashierStrings.money(expected),
          style: BaseTextStyles.metric,
        ),
      if (controller.openingCash case final opening?)
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(
              CashierStrings.opening(CashierStrings.money(opening)),
              style: BaseTextStyles.caption,
            ),
            if (change != null)
              Text(
                CashierStrings.cashChange(
                  CashierStrings.money(change, signed: true),
                ),
                style: BaseTextStyles.caption.copyWith(
                  color: change < 0 ? BaseColor.pos : BaseColor.posGreen,
                ),
              ),
          ],
        ),
    ];
  }

  Widget _shiftHeading(String? badge, bool open) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      spacing: 8,
      children: [
        Flexible(
          child: open
              ? const Text(CashierStrings.drawer, style: BaseTextStyles.caption)
              : const Text(
                  StringValue.dashboardShiftCard,
                  style: BaseTextStyles.itemTitle,
                ),
        ),
        if (badge != null) Flexible(child: _badge(badge, open)),
      ],
    );
  }

  Widget _badge(String label, bool open) => DecoratedBox(
    decoration: ShapeDecoration(
      shape: const StadiumBorder(),
      color: open ? BaseColor.posMint : BaseColor.posChip,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (open)
            const Icon(Icons.circle, size: 7, color: BaseColor.posGreen),
          Flexible(
            child: BaseFitText(
              label,
              style: BaseTextStyles.caption.copyWith(
                color: open ? BaseColor.posGreen : BaseColor.posMuted,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _shiftActions(String label, VoidCallback? action, bool open) =>
      BaseAdaptiveRow(
        minWidth: open ? 246 : 0,
        spacing: 8,
        children: [
          BaseButton.decoratedLabel(
            label: label,
            height: BaseButtonSize.compact,
            onPressed: action,
          ),
          if (open)
            BaseButton.decoratedLabel(
              label: StringValue.shiftClosingTitle,
              appearance: BaseButtonAppearance.cream,
              height: BaseButtonSize.compact,
              onPressed: () => onOpen(DashboardDestination.shifts),
            ),
        ],
      );
}

class _CashierShortcuts extends StatefulWidget {
  const _CashierShortcuts({
    required this.open,
    required this.scan,
    required this.history,
  });
  final ValueChanged<DashboardDestination> open;
  final VoidCallback scan;
  final VoidCallback history;

  @override
  State<_CashierShortcuts> createState() => _CashierShortcutsState();
}

class _CashierShortcutsState extends BaseAccountState<_CashierShortcuts> {
  @override
  Widget build(BuildContext context) => salePanel(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text(
          StringValue.dashboardShortcuts,
          style: BaseTextStyles.sectionTitle,
        ),
        BaseAdaptiveGrid(
          maxColumns: 4,
          minTileWidth: 56,
          runSpacing: 14,
          children: [
            _destination(DashboardDestination.sales),
            _tile(SalesStrings.scan, Icons.qr_code_scanner, widget.scan),
            _destination(DashboardDestination.catalog),
            _destination(DashboardDestination.invoices),
            _destination(DashboardDestination.shifts),
            _tile(CashierStrings.history, Icons.history, widget.history),
            _tile(
              StringValue.changePassword,
              Icons.lock_outline,
              changePassword,
            ),
            _tile(
              StringValue.accountInfo,
              Icons.person_outline,
              () => widget.open(DashboardDestination.profile),
            ),
          ],
        ),
      ],
    ),
    padding: 12,
  );

  Widget _destination(DashboardDestination destination) {
    final (label, _, icon) = destination.presentation;
    return _tile(label, icon, () => widget.open(destination));
  }

  Widget _tile(String label, IconData icon, VoidCallback tap) =>
      BaseButton.decorated(
        onPressed: () {
          if (Get.find<SessionGuard>().allowAction()) tap();
        },
        child: Column(
          spacing: 6,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: BaseColor.tetCreamTileSurface,
                border: Border.all(color: BaseColor.tetGoldTileBorder),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: BaseColor.pos, size: 21),
            ),
            Text(
              label,
              style: BaseTextStyles.caption.copyWith(color: BaseColor.tetInk),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
}
