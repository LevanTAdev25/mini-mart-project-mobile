import 'package:mini_mart_flutter/base/form/base_dropdown.dart';
import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_widgets.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';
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
  bool hideCurrent = true, hideNext = true;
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
    child: personal ? _personalDialog(context) : _standardDialog(context),
  );

  Widget _standardDialog(BuildContext context) => AlertDialog(
    backgroundColor: BaseColor.canvas,
    insetPadding: BaseSpacing.employeeAccountBody,
    title: BaseIdentity(
      title: widget.reset ? StringValue.resetPassword : StringValue.editStaff,
      subtitle: widget.employee?.username ?? StringValue.empty,
      icon: widget.reset ? Icons.lock_outline : Icons.manage_accounts_outlined,
    ),
    scrollable: true,
    content: _form(context),
    actions: [
      BaseButton.action(
        role: BaseButtonRole.text,
        onPressed: busy ? null : () => Navigator.pop(context),
        child: const Text(InvoiceStrings.cancel),
      ),
      BaseButton.action(
        role: BaseButtonRole.filled,
        onPressed: busy ? null : _save,
        child: busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(label),
      ),
    ],
  );

  Widget _personalDialog(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(16),
    constraints: const BoxConstraints(maxWidth: 358),
    backgroundColor: Colors.transparent,
    elevation: 0,
    child: Container(
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            offset: Offset(0, 12),
            blurRadius: 32,
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: Theme(
          data: _personalTheme(Theme.of(context)),
          child: _form(context),
        ),
      ),
    ),
  );

  ThemeData _personalTheme(ThemeData theme) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: BaseColor.loginBorder),
    );
    return theme.copyWith(
      textTheme: theme.textTheme.apply(fontFamily: StringValue.authFont),
      colorScheme: theme.colorScheme.copyWith(primary: BaseColor.pos),
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        fillColor: BaseColor.loginFill,
        enabledBorder: border,
        border: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: BaseColor.pos),
        ),
        prefixIconConstraints: const BoxConstraints.tightFor(
          width: 40,
          height: 44,
        ),
        suffixIconConstraints: const BoxConstraints.tightFor(
          width: 40,
          height: 44,
        ),
        errorMaxLines: 3,
      ),
    );
  }

  Widget _form(BuildContext context) => IgnorePointer(
    ignoring: busy,
    child: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: personal ? 14 : BaseSpacing.space12,
        crossAxisAlignment: personal
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.center,
        children: [
          if (personal) ...[
            Text(CashierStrings.passwordTitle, style: posBold(17)),
            Text(
              CashierStrings.passwordRules,
              style: posText(11, color: BaseColor.orderMuted),
            ),
            _personalField(isCurrent: true),
            _personalField(isCurrent: false),
            _warning(),
          ] else if (widget.reset)
            ..._passwords()
          else
            ..._fields(),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (personal) ...[_action(update: true), _action(update: false)],
        ],
      ),
    ),
  );

  String? _validateCurrent(String? value) =>
      value == null || value.isEmpty ? StringValue.loginPasswordRequired : null;

  Widget _personalField({required bool isCurrent}) {
    final hidden = isCurrent ? hideCurrent : hideNext;
    final title = isCurrent
        ? StringValue.currentPassword
        : StringValue.newPassword;
    return BaseTextFormField(
      label: '$title *',
      labelGap: 6,
      labelColor: BaseColor.loginLabel,
      labelWeight: FontWeight.w600,
      hintText: isCurrent
          ? StringValue.loginPasswordHint
          : StringValue.employeePasswordHint,
      controller: isCurrent ? current : next,
      validator: isCurrent
          ? _validateCurrent
          : EmployeeAccountController.validatePassword,
      obscureText: hidden,
      isSensitive: true,
      inputStyle: posText(13),
      textInputAction: isCurrent ? TextInputAction.next : TextInputAction.done,
      onFieldSubmitted: isCurrent ? null : (_) => _save(),
      prefixIcon: Center(
        child: Image.asset(StringIcon.lock, width: 16, height: 16),
      ),
      suffixIcon: _visibilityButton(isCurrent, hidden),
    );
  }

  Widget _visibilityButton(bool isCurrent, bool hidden) => IconButton(
    tooltip: hidden
        ? StringValue.loginShowPassword
        : StringValue.loginHidePassword,
    onPressed: () => setState(() {
      if (isCurrent) {
        hideCurrent = !hidden;
        return;
      }
      hideNext = !hidden;
    }),
    icon: hidden
        ? Image.asset(StringIcon.eye, width: 16, height: 16)
        : const Icon(
            Icons.visibility_off_outlined,
            size: 16,
            color: BaseColor.orderMuted,
          ),
  );

  Widget _warning() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: BaseColor.splashCream,
      border: Border.all(color: BaseColor.splashGold),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      spacing: 8,
      children: [
        posIcon('alert', 16),
        Expanded(
          child: Text(
            CashierStrings.passwordWarning,
            style: posText(
              11,
              weight: FontWeight.w500,
              color: const Color(0xFF92400E),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _action({required bool update}) {
    final radius = BorderRadius.circular(12);
    return DecoratedBox(
      decoration: _actionDecoration(radius, update),
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: Size(0, update ? 46 : 42),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: radius),
          side: update ? const BorderSide(color: Color(0x73F5D08A)) : null,
        ),
        onPressed: busy
            ? null
            : update
            ? _save
            : () => Navigator.pop(context),
        child: update && busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: BaseColor.white,
                ),
              )
            : Text(
                update ? CashierStrings.updatePassword : InvoiceStrings.cancel,
                style: posText(
                  13,
                  weight: FontWeight.w600,
                  color: update ? BaseColor.white : const Color(0xFF475569),
                ),
              ),
      ),
    );
  }

  BoxDecoration _actionDecoration(BorderRadius radius, bool update) =>
      BoxDecoration(
        borderRadius: radius,
        gradient: update ? BaseColor.posGradient : null,
        color: update ? null : BaseColor.posChip,
        boxShadow: update
            ? const [
                BoxShadow(
                  color: Color(0x426E0F1F),
                  offset: Offset(0, 5),
                  blurRadius: 14,
                ),
              ]
            : null,
      );

  List<Widget> _passwords() => [
    const Text(
      StringValue.passwordWarning,
      style: TextStyle(color: BaseColor.muted),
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
    BaseDropdown<String>(
      value: role,
      label: StringValue.accountRole,
      options: {
        if (!EmployeeRole.values.any(
          (v) => v.apiValue == widget.employee?.role,
        ))
          widget.employee!.role: widget.employee!.role,
        'MANAGER': StringValue.employeeManager,
        'CASHIER': StringValue.employeeCashier,
      },
      onChanged: (v) => setState(() => role = v),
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
    if (!await _confirmSave() || !mounted) return;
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

  Future<bool> _confirmSave() {
    final username = widget.employee?.username;
    final locking = !personal && !widget.reset && !active;
    return showBaseConfirm(
      context,
      title: personal
          ? ConfirmStrings.changePasswordTitle
          : widget.reset
          ? ConfirmStrings.resetPasswordTitle
          : ConfirmStrings.updateAccountTitle,
      icon: personal || widget.reset
          ? Icons.lock_reset_outlined
          : Icons.manage_accounts_outlined,
      message: personal
          ? ConfirmStrings.signInAgain
          : locking
          ? ConfirmStrings.lockAccountMessage
          : ConfirmStrings.check,
      danger: locking || widget.reset,
      details: [if (username != null) (ConfirmStrings.account, username)],
    );
  }

  Future<void> _submit() {
    if (personal) return widget.change!(current.text, next.text);
    final c = Get.find<EmployeeAccountController>();
    if (widget.reset) return c.reset(widget.employee!, next.text);
    return c.updateEmployee(widget.employee!, name.text, role, active);
  }
}
