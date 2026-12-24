import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/role_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/product/view/product_widgets.dart';
import '../controller/role_controller.dart';
import '../model/role.dart';

class RolePage extends BaseGetWidget<RoleController> {
  const RolePage({super.key});

  @override
  Widget buildWidgets() =>
      ProductLayout(title: RoleStrings.title, body: buildLoadingOverlay(_list));

  Widget _list() => RefreshIndicator(
    onRefresh: controller.load,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: BaseSpacing.employeeAccountBody,
      children: [
        if (controller.error.value case final message?)
          BaseButton.action(
            role: BaseButtonRole.text,
            onPressed: controller.load,
            child: Text(message),
          ),
        if (controller.admin)
          BaseButton(
            width: double.infinity,
            label: RoleStrings.create,
            onPressed: () => _form(null),
          ),
        for (final role in controller.roles)
          ListTile(
            title: Text(role.name),
            subtitle: Text(RoleStrings.count(role.userCount)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(role),
          ),
      ],
    ),
  );

  Future<void> _open(Role role) async {
    final c = controller;
    final detail = await c.detail(role);
    if (detail == null || c.isClosed) return;
    final action = await Get.dialog<String>(
      AlertDialog(
        scrollable: true,
        title: Text(detail.name),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (detail.description.isNotEmpty) Text(detail.description),
            Text(RoleStrings.count(detail.userCount)),
            if (detail.createdAt case final created?)
              Text('${RoleStrings.created} · ${InvoiceStrings.time(created)}'),
          ],
        ),
        actions: [
          BaseButton.action(
            role: BaseButtonRole.text,
            onPressed: () => Get.back(),
            child: const Text(StringValue.accountClose),
          ),
          if (c.admin && detail.removable)
            BaseButton.action(
              role: BaseButtonRole.text,
              onPressed: () => Get.back(result: RoleStrings.remove),
              child: const Text(RoleStrings.remove),
            ),
          if (c.admin)
            BaseButton.action(
              role: BaseButtonRole.filled,
              onPressed: () => Get.back(result: RoleStrings.edit),
              child: const Text(RoleStrings.edit),
            ),
        ],
      ),
    );
    if (c.isClosed) return;
    if (action == RoleStrings.edit) await _form(detail);
    if (action == RoleStrings.remove) await _delete(detail);
  }

  Future<void> _delete(Role role) async {
    final c = controller;
    final remove = await Get.dialog<bool>(
      AlertDialog(
        title: Text(RoleStrings.confirm(role.name)),
        actions: [
          BaseButton.action(
            role: BaseButtonRole.text,
            onPressed: () => Get.back(),
            child: const Text(InvoiceStrings.cancel),
          ),
          BaseButton.action(
            role: BaseButtonRole.filled,
            onPressed: () => Get.back(result: true),
            child: const Text(RoleStrings.remove),
          ),
        ],
      ),
    );
    if (remove == true && !c.isClosed) await c.remove(role);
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
          child: AlertDialog(
            scrollable: true,
            title: Text(role == null ? RoleStrings.create : RoleStrings.edit),
            content: Form(
              key: form,
              child: _fields(role, (v) => name = v, (v) => description = v),
            ),
            actions: [
              BaseButton.action(
                role: BaseButtonRole.text,
                onPressed: c.isLoadingOverlay.value ? null : () => Get.back(),
                child: const Text(InvoiceStrings.cancel),
              ),
              BaseButton.action(
                role: BaseButtonRole.filled,
                onPressed: c.isLoadingOverlay.value
                    ? null
                    : () async {
                        if (!form.currentState!.validate()) return;
                        final saved = await c.save(role, name, description);
                        if (saved && !c.isClosed) Get.back();
                      },
                child: const Text(StringValue.accountEdit),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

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
