import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import '../controller/employee_account_controller.dart';
import '../model/create_employee_request.dart';

class AccountDialog extends StatefulWidget {
  const AccountDialog({
    super.key,
    this.employee,
    this.reset = false,
    this.change,
  });
  final Employee? employee;
  final bool reset;
  final Future<void> Function(String, String)? change;
  @override
  State<AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<AccountDialog> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.employee?.name);
  final current = TextEditingController(), next = TextEditingController();
  late String role = widget.employee?.role ?? '';
  late bool active = widget.employee?.active ?? false;
  bool busy = false;
  String? error;
  bool get personal => widget.employee == null;
  String get label => personal
      ? StringValue.changePassword
      : widget.reset
      ? StringValue.resetPassword
      : StringValue.accountEdit;
  @override
  void dispose() {
    name.dispose();
    current.dispose();
    next.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      backgroundColor: BaseColor.canvas,
      insetPadding: BaseSpacing.employeeAccountBody,
      title: BaseIdentity(
        title: personal
            ? StringValue.changePassword
            : widget.reset
            ? StringValue.resetPassword
            : StringValue.editStaff,
        subtitle: widget.employee?.username ?? StringValue.empty,
        icon: personal || widget.reset
            ? Icons.lock_outline
            : Icons.manage_accounts_outlined,
      ),
      scrollable: true,
      content: _form(context),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text(InvoiceStrings.cancel),
        ),
        FilledButton(
          onPressed: busy ? null : _save,
          child: busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(label),
        ),
      ],
    ),
  );

  Widget _form(BuildContext context) => IgnorePointer(
    ignoring: busy,
    child: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: BaseSpacing.space12,
        children: [
          if (personal || widget.reset) ..._passwords() else ..._fields(),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
  );

  List<Widget> _passwords() => [
    const Text(
      StringValue.passwordWarning,
      style: TextStyle(color: BaseColor.muted),
    ),
    if (personal)
      BaseTextFormField(
        label: StringValue.currentPassword,
        hintText: StringValue.loginPasswordHint,
        obscureText: true,
        isSensitive: true,
        controller: current,
        validator: (v) =>
            v == null || v.isEmpty ? StringValue.loginPasswordRequired : null,
      ),
    BaseTextFormField(
      label: StringValue.newPassword,
      hintText: StringValue.employeePasswordHint,
      obscureText: true,
      isSensitive: true,
      controller: next,
      validator: EmployeeAccountController.validatePassword,
    ),
  ];

  List<Widget> _fields() => [
    BaseTextFormField(
      label: StringValue.employeeNameLabel,
      hintText: StringValue.employeeNameHint,
      controller: name,
      validator: Get.find<EmployeeAccountController>().validateFullName,
    ),
    DropdownButtonFormField<String>(
      decoration: const InputDecoration(labelText: StringValue.accountRole),
      initialValue: role,
      isExpanded: true,
      items: const [
        DropdownMenuItem(
          value: 'MANAGER',
          child: Text(StringValue.employeeManager),
        ),
        DropdownMenuItem(
          value: 'CASHIER',
          child: Text(StringValue.employeeCashier),
        ),
      ],
      onChanged: (v) => setState(() => role = v!),
    ),
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(active ? StringValue.active : StringValue.locked),
      value: active,
      onChanged: (v) => setState(() => active = v),
    ),
  ];

  Future<void> _save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await _submit();
      if (mounted) Navigator.pop(context, true);
    } on BaseErrorResponse catch (e) {
      error = e.serverMessage ?? e.message ?? StringValue.accountError;
    } catch (_) {
      error = StringValue.accountError;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _submit() {
    if (personal) return widget.change!(current.text, next.text);
    final c = Get.find<EmployeeAccountController>();
    if (widget.reset) return c.reset(widget.employee!, next.text);
    return c.updateEmployee(widget.employee!, name.text, role, active);
  }
}
