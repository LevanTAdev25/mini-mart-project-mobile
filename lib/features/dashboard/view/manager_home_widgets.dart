import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mini_mart_flutter/base/navigation/base_bottom_navigation.dart';
import 'package:mini_mart_flutter/base/responsive/base_adaptive_grid.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/manager_home_strings.dart';
import 'package:mini_mart_flutter/const/manager_home_text_styles.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

typedef ManagerOpItem = ({String label, String icon, VoidCallback onTap});

class ManagerSvgIcon extends StatelessWidget {
  const ManagerSvgIcon(this.asset, {super.key, required this.size, this.color});

  final String asset;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(
        color ?? IconTheme.of(context).color!,
        BlendMode.srcIn,
      ),
      excludeFromSemantics: true,
    );
  }
}

class ManagerOperationsCard extends StatelessWidget {
  const ManagerOperationsCard({super.key, required this.items});

  final List<ManagerOpItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BaseColor.tetGoldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              ManagerHomeStrings.operationsTitle,
              style: ManagerHomeTextStyles.sectionTitle,
            ),
          ),
          const SizedBox(height: 10),
          _buildGrid(),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    return BaseAdaptiveGrid(
      maxColumns: 4,
      minTileWidth: 56,
      runSpacing: 10,
      children: [
        for (final item in items)
          _OperationTile(label: item.label, icon: item.icon, onTap: item.onTap),
      ],
    );
  }
}

class _OperationTile extends StatelessWidget {
  const _OperationTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: BaseColor.tetCreamTileSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: BaseColor.tetGoldTileBorder),
              ),
              alignment: Alignment.center,
              child: ManagerSvgIcon(
                icon,
                size: 21,
                color: BaseColor.tetCrimsonText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: ManagerHomeTextStyles.operationLabel,
            ),
          ],
        ),
      ),
    );
  }
}

class ManagerBottomNav extends StatelessWidget {
  const ManagerBottomNav({
    super.key,
    required this.onSelect,
    required this.onScan,
    this.selected = DashboardDestination.overview,
  });

  final ValueChanged<DashboardDestination> onSelect;
  final VoidCallback onScan;
  final DashboardDestination selected;

  @override
  Widget build(BuildContext context) {
    return BaseBottomNavigation(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Container(
        height: 72,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: BaseColor.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: BaseColor.tetGoldNavBorder),
          boxShadow: const [
            BoxShadow(
              color: BaseColor.tetNavShadow,
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: _buildTabs(),
      ),
    );
  }

  Widget _buildTabs() {
    return Row(
      children: [
        _NavTab(
          label: ManagerHomeStrings.navHome,
          icon: StringIcon.icHome,
          active: selected == DashboardDestination.overview,
          onTap: () => onSelect(DashboardDestination.overview),
        ),
        _NavTab(
          label: ManagerHomeStrings.navInventory,
          icon: StringIcon.icPackage,
          active: selected == DashboardDestination.inventory,
          onTap: () => onSelect(DashboardDestination.inventory),
        ),
        Expanded(
          child: Center(child: _ScanFab(onTap: onScan)),
        ),
        _NavTab(
          label: ManagerHomeStrings.navShiftsAndOrders,
          icon: StringIcon.icClipboardCheck,
          active: selected == DashboardDestination.shifts,
          onTap: () => onSelect(DashboardDestination.shifts),
        ),
        _NavTab(
          label: ManagerHomeStrings.navReports,
          icon: StringIcon.icBarChart,
          active: selected == DashboardDestination.reports,
          onTap: () => onSelect(DashboardDestination.reports),
        ),
      ],
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.label,
    required this.icon,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final String icon;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = BaseButtonAppearance.nav.foreground(active);
    return Expanded(
      child: BaseButton.decorated(
        onPressed: onTap,
        selected: active,
        height: BaseBottomNavigation.itemMinimumHeight,
        appearance: BaseButtonAppearance.nav,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ManagerSvgIcon(icon, size: 20, color: color),
            const SizedBox(height: 3),
            BaseFitText(
              label,
              alignment: Alignment.center,
              style: active
                  ? ManagerHomeTextStyles.selectedTab
                  : ManagerHomeTextStyles.unselectedTab,
            ),
            if (active) ...[
              const SizedBox(height: 3),
              Container(
                width: 14,
                height: 3,
                decoration: BoxDecoration(
                  color: BaseButtonAppearance.nav.navIndicator(active),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScanFab extends StatelessWidget {
  const _ScanFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: ManagerHomeStrings.navScanTooltip,
      child: BaseButton.decorated(
        onPressed: onTap,
        height: 50,
        width: 50,
        appearance: BaseButtonAppearance.scan,
        child: const Center(
          heightFactor: 1,
          child: ManagerSvgIcon(StringIcon.icScan, size: 24),
        ),
      ),
    );
  }
}
