import 'package:mini_mart_flutter/base/form/base_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/manager_account_strings.dart';
import 'package:mini_mart_flutter/const/role_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import '../controller/employee_account_controller.dart';
import '../model/create_employee_request.dart';
import 'account_dialog.dart';
import 'employee_account_page.dart';
import 'manager_link_row.dart';

class StaffPage extends BaseGetWidget<EmployeeAccountController> {
  const StaffPage({super.key});

  @override
  RefreshCallback? get networkRefresh => controller.loadStaff;

  @override
  Widget buildWidgets() => Builder(
    builder: (context) => RefreshIndicator(
      color: BaseColor.tetBurgundy,
      onRefresh: controller.loadStaff,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(
          context,
        ).copyWith(physics: const AlwaysScrollableScrollPhysics()),
        child: Obx(_page),
      ),
    ),
  );

  Widget _page() => ManagerProductScaffold(
    title: StringValue.employees,
    children: [
      _filters(),
      ManagerSecondaryButton(
        label: RoleStrings.title,
        onPressed: () => Get.toNamed<void>(AppPages.roles),
      ),
      _list(),
      ..._status(),
      if (controller.admin)
        ManagerPrimaryButton(
          label: StringValue.employeeAccountTitle,
          onPressed: _create,
        )
      else
        const ManagerNoticeBanner(message: ManagerAccountStrings.staffNotice),
    ],
  );

  Future<void> _create() async {
    final c = controller;
    final saved = await Get.to<bool>(() => const EmployeeAccountPage());
    if (c.isClosed) return;
    c.resetForm();
    if (saved == true) await c.loadStaff();
  }

  Widget _list() {
    final users = controller.staff.toList();
    final loading = controller.isShowLoading.value;
    if (users.isEmpty && loading) return _skeleton();
    if (users.isEmpty) return const SizedBox.shrink();
    return ManagerProductCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            ManagerAccountStrings.staffList,
            style: BaseTextStyles.sectionTitle,
          ),
          for (final (index, user) in users.indexed) ...[
            if (index > 0)
              const Divider(height: 1, color: BaseColor.tetGoldBorder),
            _row(user),
          ],
        ],
      ),
    );
  }

  Widget _skeleton() => ManagerProductCard(
    child: BaseSkeleton(
      placeholder: Column(
        spacing: BaseSpacing.space16,
        children: [
          BaseSkeleton.block(height: 40, radius: 12),
          BaseSkeleton.block(height: 40, radius: 12),
          BaseSkeleton.block(height: 40, radius: 12),
        ],
      ),
      child: const SizedBox(height: 152, width: double.infinity),
    ),
  );

  List<Widget> _status() {
    final error = controller.staffError.value;
    final loading = controller.isShowLoading.value;
    final empty = controller.staff.isEmpty;
    final more = controller.more.value;
    if (loading) return [if (!empty) _skeleton()];
    if (error != null) {
      return [
        BaseNotice(error, retry: () => controller.loadStaff(next: !empty)),
      ];
    }
    if (more) {
      return [
        ManagerSecondaryButton(
          label: InvoiceStrings.more,
          onPressed: () => controller.loadStaff(next: true),
        ),
      ];
    }
    if (!empty) return const [];
    return const [
      BaseNotice(StringValue.emptyUsers, icon: Icons.people_outline),
    ];
  }

  Widget _filters() => ManagerProductCard(
    child: ProductFields(
      children: [
        _filter<String>(StringValue.accountRole, controller.staffRole, const {
          'ADMIN': StringValue.adminRole,
          'CASHIER': StringValue.employeeCashier,
          'MANAGER': StringValue.employeeManager,
        }),
        _filter<bool>(StringValue.staffStatus, controller.active, const {
          true: StringValue.active,
          false: StringValue.locked,
        }),
      ],
    ),
  );

  Widget _filter<T>(String label, Rxn<T> selected, Map<T, String> choices) =>
      BaseDropdown<T?>(
        value: selected.value,
        label: label,
        options: {null: StringValue.all, ...choices},
        onChanged: controller.isShowLoading.value
            ? null
            : (v) {
                selected.value = v;
                controller.loadStaff();
              },
      );

  Widget _row(Employee user) => ManagerLinkRow(
    icon: user.active ? Icons.person_outline : Icons.lock_outline,
    title: user.name.isEmpty ? user.username : user.name,
    subtitle: _subtitle(user),
    trailing: !controller.admin || user.role == 'ADMIN' ? null : _menu(user),
  );

  String _subtitle(Employee user) {
    final role = switch (user.role) {
      'CASHIER' => StringValue.employeeCashier,
      'MANAGER' => StringValue.employeeManager,
      'ADMIN' => StringValue.adminRole,
      _ => user.role,
    };
    final self = Get.find<AuthService>().getToken()?.user?.id == user.id;
    return [
      if (user.name.isNotEmpty) '@${user.username}',
      role,
      user.active ? StringValue.active : StringValue.locked,
      if (self) ManagerAccountStrings.you,
    ].join(' · ');
  }

  Widget _menu(Employee user) => PopupMenuButton<bool>(
    icon: const Icon(Icons.more_horiz_rounded),
    onSelected: (reset) async {
      final saved = await Get.dialog<bool>(
        AccountDialog(employee: user, reset: reset),
        barrierDismissible: false,
      );
      if (saved == true && reset) {
        Get.rawSnackbar(message: StringValue.passwordDone);
      }
    },
    itemBuilder: (_) => const [
      PopupMenuItem(value: false, child: Text(StringValue.editStaff)),
      PopupMenuItem(value: true, child: Text(StringValue.resetPassword)),
    ],
  );
}
