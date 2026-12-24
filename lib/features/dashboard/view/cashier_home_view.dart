part of 'dashboard.dart';

class CashierHomeView extends GetView<DashboardController> {
  const CashierHomeView({
    super.key,
    required this.onOpen,
    required this.onScan,
    required this.onHistory,
  });
  final ValueChanged<DashboardDestination> onOpen;
  final VoidCallback onScan;
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) => BaseWidget(
    safeTop: false,
    backgroundColor: BaseColor.loginFill,
    body: SingleChildScrollView(
      child: Stack(
        children: [
          _cashierBackdrop(context),
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: BaseSize.dashboardFooterMaxWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      Obx(_cashierGreeting),
                      Obx(
                        () => _buildShiftHero(context, controller.shiftStatus),
                      ),
                      _CashierShortcuts(
                        open: onOpen,
                        scan: onScan,
                        history: onHistory,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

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
          style: posBold(15, BaseColor.white),
        ),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ManagerHomeStrings.greeting,
              style: posText(12, color: BaseColor.tetGreeting),
            ),
            Text(controller.cashierName, style: posBold(18, BaseColor.white)),
          ],
        ),
      ),
    ],
  );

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
        () => onOpen(DashboardDestination.shifts),
      ),
      DashboardShiftStatus.open => (
        StringValue.dashboardShiftOpen,
        StringValue.dashboardShiftOpenDescription,
        StringValue.dashboardResumeSales,
        () => onOpen(DashboardDestination.sales),
      ),
      DashboardShiftStatus.error => (
        null,
        controller.shiftError,
        StringValue.dashboardRetry,
        controller.loadShift,
      ),
    };
    return _shiftCard(context, status, badge, description, label, action);
  }

  Widget _shiftCard(
    BuildContext context,
    DashboardShiftStatus status,
    String? badge,
    String description,
    String? label,
    VoidCallback? action,
  ) {
    return salePanel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          _shiftHeading(badge, status == DashboardShiftStatus.open),
          Text(description, style: posText(13, color: BaseColor.posMuted)),
          if (label != null)
            _shiftActions(
              context,
              label,
              action,
              status == DashboardShiftStatus.open,
            ),
        ],
      ),
    );
  }

  Widget _shiftHeading(String? badge, bool open) => Wrap(
    spacing: 12,
    runSpacing: 6,
    children: [
      Text(StringValue.dashboardShiftCard, style: posBold(14)),
      if (badge != null)
        DecoratedBox(
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            color: open ? BaseColor.posMint : BaseColor.posChip,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Text(
              badge,
              style: posBold(
                11,
                open ? BaseColor.posGreen : BaseColor.posMuted,
              ),
            ),
          ),
        ),
    ],
  );

  Widget _shiftActions(
    BuildContext context,
    String label,
    VoidCallback? action,
    bool open,
  ) => Row(
    spacing: 8,
    children: [
      Expanded(
        child: BaseButton.decorated(
          appearance: BaseButtonAppearance.primary,
          height: BaseButtonSize.compact,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          onPressed: action,
          child: BaseFitText(
            label,
            alignment: Alignment.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: BaseColor.tetWarmWhite,
            ),
          ),
        ),
      ),
      if (open)
        Expanded(
          child: BaseButton.decorated(
            appearance: BaseButtonAppearance.cream,
            height: BaseButtonSize.compact,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            onPressed: () => onOpen(DashboardDestination.shifts),
            child: const BaseFitText(
              StringValue.shiftClosingTitle,
              alignment: Alignment.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: BaseColor.tetCrimsonText,
              ),
            ),
          ),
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
        Text(StringValue.dashboardShortcuts, style: posBold(14)),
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

  Widget _tile(String label, IconData icon, VoidCallback tap) => InkWell(
    onTap: () {
      if (Get.find<SessionGuard>().allowAction()) tap();
    },
    child: Column(
      spacing: 6,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: BaseColor.tetCreamTileSurface,
            border: Border.all(color: BaseColor.tetGoldTileBorder),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: BaseColor.pos, size: 21),
        ),
        Text(label, style: posText(10), textAlign: TextAlign.center),
      ],
    ),
  );
}
