import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/const/role_strings.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';

import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import '../controller/employee_account_controller.dart';
import '../model/create_employee_request.dart';
import 'account_dialog.dart';
import 'employee_account_page.dart';

class StaffPage extends BaseGetWidget<EmployeeAccountController> {
  const StaffPage({super.key});
  @override
  Widget buildWidgets() => ProductLayout(
    title: StringValue.dashboardAccounts,
    footer: !controller.admin
        ? null
        : SafeArea(
            top: false,
            minimum: BaseSpacing.employeeAccountFooter,
            child: BaseButton(
              width: double.infinity,
              label: StringValue.employeeAccountTitle,
              trailingIcon: Icons.person_add_alt_rounded,
              onPressed: _create,
            ),
          ),
    body: Obx(_body),
  );

  Future<void> _create() async {
    final c = controller;
    final saved = await Get.to<bool>(() => const EmployeeAccountPage());
    if (c.isClosed) return;
    c.resetForm();
    if (saved == true) await c.loadStaff();
  }

  Widget _body() {
    final error = controller.staffError.value;
    final loading = controller.isShowLoading.value;
    final users = controller.staff.toList();
    final more = controller.more.value;
    final filters = _filters();
    return RefreshIndicator(
      onRefresh: controller.loadStaff,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: BaseSpacing.employeeAccountBody,
        itemCount: users.length + 2,
        separatorBuilder: (_, _) => const SizedBox(height: BaseSpacing.space12),
        itemBuilder: (context, i) {
          if (i == 0) return filters;
          if (i <= users.length) return _row(users[i - 1]);
          if (loading) return Center(child: BaseWidget.buildLoading());
          if (error != null) {
            return BaseNotice(
              error,
              retry: () => controller.loadStaff(next: users.isNotEmpty),
            );
          }
          if (more) {
            return BaseButton.action(
              role: BaseButtonRole.text,
              onPressed: () => controller.loadStaff(next: true),
              child: const Text(InvoiceStrings.more),
            );
          }
          if (users.isEmpty) {
            return const BaseNotice(
              StringValue.emptyUsers,
              icon: Icons.people_outline,
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _filters() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: BaseSpacing.space16,
    children: [
      ProductHeading(
        eyebrow: StringValue.staffHeading,
        title: StringValue.employees,
        subtitle: controller.admin ? StringValue.staffHint : RoleStrings.staff,
      ),
      BaseButton.action(
        role: BaseButtonRole.outlined,
        onPressed: () => Get.toNamed<void>(AppPages.roles),
        icon: const Icon(Icons.badge_outlined),
        child: const Text(RoleStrings.title),
      ),
      ProductFields(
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
    ],
  );

  Widget _filter<T>(String label, Rxn<T> selected, Map<T, String> choices) =>
      DropdownButtonFormField<T>(
        initialValue: selected.value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          floatingLabelBehavior: FloatingLabelBehavior.always,
        ),
        items: [
          DropdownMenuItem<T>(child: const Text(StringValue.all)),
          for (final choice in choices.entries)
            DropdownMenuItem<T>(
              value: choice.key,
              child: Text(
                choice.value,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
        ],
        onChanged: controller.isShowLoading.value
            ? null
            : (v) {
                selected.value = v;
                controller.loadStaff();
              },
      );

  Widget _row(Employee user) {
    final role = switch (user.role) {
      'CASHIER' => StringValue.employeeCashier,
      'MANAGER' => StringValue.employeeManager,
      'ADMIN' => StringValue.adminRole,
      _ => user.role,
    };
    return ProductPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: BaseSpacing.space12,
        children: [
          BaseIdentity(
            title: user.name.isEmpty ? user.username : user.name,
            subtitle: user.name.isEmpty
                ? '${StringValue.accountUserId} #${user.id}'
                : '@${user.username}',
            tint: user.active ? BaseColor.lavender : BaseColor.peach,
            trailing: !controller.admin || user.role == 'ADMIN'
                ? null
                : _menu(user),
          ),
          Wrap(
            spacing: BaseSpacing.space6,
            runSpacing: BaseSpacing.space6,
            children: [
              BaseBadge(role, icon: Icons.badge_outlined),
              BaseBadge(
                user.active ? StringValue.active : StringValue.locked,
                color: user.active ? BaseColor.lime : BaseColor.pink,
                icon: user.active
                    ? Icons.check_circle_outline
                    : Icons.lock_outline,
              ),
            ],
          ),
        ],
      ),
    );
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
