part of 'dashboard.dart';

class AdminHomeView extends GetView<DashboardController> {
  const AdminHomeView({super.key, required this.onOpen});
  final ValueChanged<DashboardDestination> onOpen;

  @override
  Widget build(BuildContext context) {
    final access = controller.access;
    return BaseWidget(
      appBar: BaseAppBar(title: StringValue.splashTitle),
      backgroundColor: BaseColor.canvas,
      footer: DashboardNavigation(
        tabs: access.tabs,
        selected: DashboardDestination.overview,
        onSelected: (destination) => onOpen(destination),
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

  Widget _buildHero(BuildContext context) => _DashboardHero(
    title: StringValue.dashboardReportCard,
    description: StringValue.dashboardReportsDescription,
    actionLabel: StringValue.dashboardViewReport,
    onAction: () => onOpen(DashboardDestination.reports),
  );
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
                  onTap: () => onOpen(destination),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String description;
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
