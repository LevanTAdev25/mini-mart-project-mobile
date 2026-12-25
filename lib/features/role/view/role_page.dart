import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/employee_account/view/manager_link_row.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/base/dialog/base_surface_dialog.dart';
import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/role_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import '../controller/role_controller.dart';
import '../model/role.dart';

class RolePage extends BaseGetWidget<RoleController> {
  const RolePage({super.key});

  @override
  RefreshCallback? get networkRefresh => controller.load;

  @override
  Widget buildWidgets() => buildLoadingOverlay(
    () => Builder(
      builder: (context) => RefreshIndicator(
        color: BaseColor.tetBurgundy,
        onRefresh: controller.load,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(
            context,
          ).copyWith(physics: const AlwaysScrollableScrollPhysics()),
          child: Obx(_list),
        ),
      ),
    ),
  );

  Widget _list() => ManagerProductScaffold(
    title: RoleStrings.title,
    children: [
      if (controller.isShowLoading.value)
        ManagerProductCard(child: BaseSkeleton.rows(height: 56))
      else ...[
        if (controller.error.value case final message?)
          ManagerSecondaryButton(label: message, onPressed: controller.load),
        if (controller.roles.isNotEmpty) _roleCard(),
      ],
      if (controller.admin && !controller.isShowLoading.value)
        ManagerPrimaryButton(
          label: RoleStrings.create,
          onPressed: () => _form(null),
        ),
    ],
  );

  Widget _roleCard() => ManagerProductCard(
    child: Column(
      children: [
        for (final (index, role) in controller.roles.indexed) ...[
          if (index > 0)
            const Divider(height: 1, color: BaseColor.tetGoldBorder),
          ManagerLinkRow(
            icon: Icons.badge_outlined,
            title: role.name,
            subtitle: RoleStrings.count(role.userCount),
            onTap: () => _open(role),
          ),
        ],
      ],
    ),
  );

  Future<void> _open(Role role) async {
    final c = controller;
    final detail = await c.detail(role);
    if (detail == null || c.isClosed) return;
    final action = await Get.dialog<String>(_detailDialog(detail));
    if (c.isClosed) return;
    if (action == RoleStrings.edit) await _form(detail);
    if (action == RoleStrings.remove) await _delete(detail);
  }

  Widget _detailDialog(Role detail) => BaseSurfaceDialog(
    children: [
      Text(detail.name, style: BaseTextStyles.screenTitle),
      if (detail.description.isNotEmpty) Text(detail.description),
      Text(RoleStrings.count(detail.userCount)),
      if (detail.createdAt case final created?)
        Text('${RoleStrings.created} · ${InvoiceStrings.time(created)}'),
      if (controller.admin && detail.removable)
        ManagerDangerButton(
          label: RoleStrings.remove,
          onPressed: () => Get.back(result: RoleStrings.remove),
        ),
      if (controller.admin)
        ManagerPrimaryButton(
          label: RoleStrings.edit,
          onPressed: () => Get.back(result: RoleStrings.edit),
        ),
      ManagerSecondaryButton(
        label: StringValue.accountClose,
        onPressed: () => Get.back(),
      ),
    ],
  );

  Future<void> _delete(Role role) async {
    final c = controller;
    final remove = await showBaseConfirm(
      Get.overlayContext!,
      title: RoleStrings.confirm(role.name),
      icon: Icons.delete_outline_rounded,
      message: ConfirmStrings.irreversible,
      confirmLabel: RoleStrings.remove,
      danger: true,
    );
    if (remove && !c.isClosed) await c.remove(role);
  }

  Future<void> _form(Role? role) async {
    final c = controller;
    final form = GlobalKey<FormState>();
    var name = role?.name ?? '';
    var description = role?.description ?? '';
    c.error.value = null;
    await Get.dialog<void>(
      Obx(
        () => PopScope(
          canPop: !c.isLoadingOverlay.value,
          child: _formDialog(
            role,
            Form(
              key: form,
              child: _fields(role, (v) => name = v, (v) => description = v),
            ),
            () => _save(form, role, () => (name, description)),
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  Widget _formDialog(Role? role, Widget form, VoidCallback save) {
    final busy = controller.isLoadingOverlay.value;
    return BaseSurfaceDialog(
      children: [
        Text(
          role == null ? RoleStrings.create : RoleStrings.edit,
          style: BaseTextStyles.screenTitle,
        ),
        form,
        BaseDialogActions(
          secondary: ManagerSecondaryButton(
            muted: true,
            label: InvoiceStrings.cancel,
            onPressed: busy ? null : () => Get.back(),
          ),
          primary: ManagerPrimaryButton(
            label: StringValue.accountEdit,
            onPressed: busy ? null : save,
          ),
        ),
      ],
    );
  }

  Future<void> _save(
    GlobalKey<FormState> form,
    Role? role,
    (String, String) Function() input,
  ) async {
    final c = controller;
    if (!form.currentState!.validate()) return;
    final (name, description) = input();
    if (!await _confirmSave(role, name)) return;
    final saved = await c.save(role, name, description);
    if (saved && !c.isClosed) Get.back();
  }

  Future<bool> _confirmSave(Role? role, String name) => showBaseConfirm(
    Get.overlayContext!,
    title: role == null
        ? ConfirmStrings.createRoleTitle
        : ConfirmStrings.saveRoleTitle,
    icon: Icons.admin_panel_settings_outlined,
    details: [(RoleStrings.name, name.trim())],
  );

  Widget _fields(
    Role? role,
    ValueChanged<String> name,
    ValueChanged<String> description,
  ) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      TextFormField(
        initialValue: role?.name,
        readOnly: role?.system == true,
        decoration: const InputDecoration(
          labelText: RoleStrings.name,
          errorMaxLines: 3,
        ),
        validator: controller.validate,
        onChanged: name,
      ),
      TextFormField(
        initialValue: role?.description,
        decoration: const InputDecoration(labelText: RoleStrings.description),
        onChanged: description,
      ),
      if (controller.error.value case final message?) Text(message),
    ],
  );
}
