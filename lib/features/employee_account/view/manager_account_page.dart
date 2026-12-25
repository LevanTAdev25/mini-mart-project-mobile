import 'package:mini_mart_flutter/base/widget/base_network_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/appbar/base_account_menu.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/manager_account_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/dashboard/controller/profile_controller.dart';
import 'package:mini_mart_flutter/features/employee_account/view/manager_link_row.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';

class ManagerAccountPage extends StatefulWidget {
  const ManagerAccountPage({super.key});

  @override
  State<ManagerAccountPage> createState() => _ManagerAccountPageState();
}

class _ManagerAccountPageState extends BaseAccountState<ManagerAccountPage> {
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !loggingOut,
    child: AbsorbPointer(
      absorbing: loggingOut,
      child: ManagerProductScaffold(
        title: ManagerAccountStrings.account,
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
          _links(),
          if (loggingOut) const LinearProgressIndicator(),
          ManagerSecondaryButton(
            label: ManagerAccountStrings.logoutDevice,
            onPressed: () => logout(),
          ),
          ManagerDangerButton(
            label: ManagerAccountStrings.logoutAll,
            onPressed: () => logout(all: true),
          ),
        ],
      ),
    ),
  );

  Widget _identity(ProfileController controller) {
    final loading = controller.isShowLoading.value;
    if (loading) return _identitySkeleton();
    if (controller.failed.value) {
      return ManagerProductCard(
        child: Column(
          spacing: BaseSpacing.space12,
          children: [
            const Text(StringValue.accountInfoUnavailable),
            ManagerSecondaryButton(
              label: StringValue.dashboardRetry,
              onPressed: controller.load,
            ),
          ],
        ),
      );
    }
    return _profile(controller);
  }

  Widget _identitySkeleton() => BaseSkeleton(
    placeholder: Row(
      spacing: BaseSpacing.space16,
      children: [
        BaseSkeleton.block(width: 70, height: 70, radius: 35),
        BaseSkeleton.block(width: 180, height: 56),
      ],
    ),
    child: const SizedBox(height: 82, width: double.infinity),
  );

  Widget _profile(ProfileController c) => Row(
    spacing: BaseSpacing.space16,
    children: [
      CircleAvatar(
        radius: 35,
        backgroundColor: BaseColor.pink,
        child: Text(
          c.initials,
          style: BaseTextStyles.screenTitle.copyWith(
            color: BaseColor.tetBurgundy,
          ),
        ),
      ),
      Expanded(child: _names(c)),
    ],
  );

  Widget _names(ProfileController c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: BaseSpacing.space4,
    children: [
      Text(c.name, style: BaseTextStyles.screenTitle),
      if (c.username.isNotEmpty)
        Text('@${c.username}', style: BaseTextStyles.body),
      Text(ManagerAccountStrings.managerRole, style: BaseTextStyles.caption),
    ],
  );

  Widget _links() => ManagerProductCard(
    child: Column(
      children: [
        ManagerLinkRow(
          icon: Icons.schedule_rounded,
          title: ManagerAccountStrings.myShift,
          subtitle: ManagerAccountStrings.myShiftHint,
          onTap: () => Get.toNamed<void>(AppPages.shifts),
        ),
        const Divider(height: 1, color: BaseColor.tetGoldBorder),
        ManagerLinkRow(
          icon: Icons.people_outline,
          title: ManagerAccountStrings.staff,
          subtitle: ManagerAccountStrings.staffHint,
          onTap: () => Get.toNamed<void>(AppPages.employeeAccount),
        ),
        const Divider(height: 1, color: BaseColor.tetGoldBorder),
        ManagerLinkRow(
          icon: Icons.lock_outline,
          title: StringValue.changePassword,
          subtitle: ManagerAccountStrings.passwordHint,
          onTap: changePassword,
        ),
      ],
    ),
  );
}
