import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/base/widget/base_network_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/appbar/base_account_menu.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/dashboard/controller/profile_controller.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.onBack,
    required this.onHistory,
    required this.onOrders,
  });
  final VoidCallback onBack;
  final VoidCallback onHistory;
  final VoidCallback onOrders;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends BaseAccountState<ProfilePage> {
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !loggingOut,
    child: AbsorbPointer(
      absorbing: loggingOut,
      child: saleLayout(
        context,
        title: CashierStrings.profile,
        onBack: widget.onBack,
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          children: [
            GetBuilder<ProfileController>(
              global: false,
              init: ProfileController(),
              builder: (controller) => BaseNetworkRefresh(
                controller: controller,
                refresh: controller.load,
                child: Obx(() => _identity(controller)),
              ),
            ),
            const SizedBox(height: 16),
            _links(),
            const SizedBox(height: 16),
            if (loggingOut) const LinearProgressIndicator(),
            _logoutLinks(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    ),
  );

  Widget _identity(ProfileController c) {
    if (c.isShowLoading.value) return salePanel(saleSkeleton());
    if (c.failed.value) {
      return salePanel(
        Column(
          children: [
            const Text(StringValue.accountInfoUnavailable),
            BaseButton.action(
              role: BaseButtonRole.text,
              onPressed: c.load,
              child: const Text(StringValue.dashboardRetry),
            ),
          ],
        ),
      );
    }
    return _identityCard(c);
  }

  Widget _identityCard(ProfileController c) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: BaseColor.posGradient,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      spacing: 14,
      children: [
        _avatar(c.initials),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                c.name,
                style: BaseTextStyles.sectionTitle.copyWith(
                  color: BaseColor.white,
                ),
              ),
              if (c.username.isNotEmpty)
                Text(
                  '@${c.username}',
                  style: BaseTextStyles.body.copyWith(color: BaseColor.white),
                ),
              Text(
                c.role,
                style: BaseTextStyles.caption.copyWith(
                  color: BaseColor.splashGold,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _avatar(String initials) => CircleAvatar(
    radius: 26,
    backgroundColor: BaseColor.splashCream,
    child: Text(
      initials,
      style: BaseTextStyles.screenTitle.copyWith(color: BaseColor.pos),
    ),
  );

  Widget _links() => salePanel(
    Column(
      children: [
        _item(
          Icons.lock_outline,
          StringValue.changePassword,
          CashierStrings.passwordHint,
          changePassword,
        ),
        const Divider(color: BaseColor.posLine),
        _item(
          Icons.history_rounded,
          CashierStrings.history,
          CashierStrings.historyHint,
          widget.onHistory,
        ),
        const Divider(color: BaseColor.posLine),
        _item(
          Icons.receipt_long_outlined,
          CashierStrings.invoices,
          CashierStrings.invoicesHint,
          widget.onOrders,
        ),
      ],
    ),
    padding: 8,
  );

  Widget _logoutLinks() => salePanel(
    Column(
      children: [
        _item(
          Icons.logout_rounded,
          CashierStrings.logout,
          CashierStrings.logoutHint,
          () => logout(),
          titleColor: BaseColor.returnText,
        ),
        const Divider(color: BaseColor.posLine),
        _item(
          Icons.devices,
          CashierStrings.logoutAll,
          CashierStrings.logoutAllHint,
          () => logout(all: true),
          titleColor: BaseColor.returnText,
        ),
      ],
    ),
    padding: 8,
  );

  Widget _item(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback tap, {
    Color titleColor = BaseColor.loginInk,
  }) => Material(
    color: BaseColor.transparent,
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
      horizontalTitleGap: 10,
      leading: CircleAvatar(
        backgroundColor: BaseColor.loginCanvas,
        child: Icon(icon, size: 20, color: BaseColor.pos),
      ),
      title: Text(
        title,
        style: BaseTextStyles.itemTitle.copyWith(color: titleColor),
      ),
      subtitle: Text(subtitle, style: BaseTextStyles.caption),
      trailing: const Icon(
        Icons.chevron_right,
        color: BaseColor.posMuted,
        size: 18,
      ),
      onTap: tap,
    ),
  );
}
