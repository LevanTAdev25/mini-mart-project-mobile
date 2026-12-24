import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/manager_account_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/employee_account/controller/employee_account_controller.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class ManagerPasswordPage extends StatefulWidget {
  const ManagerPasswordPage({super.key, required this.change});

  final Future<void> Function(String current, String next) change;

  @override
  State<ManagerPasswordPage> createState() => _ManagerPasswordPageState();
}

class _ManagerPasswordPageState extends State<ManagerPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: ManagerProductScaffold(
      title: StringValue.changePassword,
      children: [
        ManagerProductCard(child: _fields()),
        const ManagerNoticeBanner(
          message: ManagerAccountStrings.passwordNotice,
          icon: StringIcon.icAlert,
        ),
        if (_error case final message?) Text(message),
        ManagerPrimaryButton(
          label: StringValue.changePassword,
          onPressed: _busy ? null : _save,
        ),
        ManagerSecondaryButton(
          muted: true,
          label: InvoiceStrings.cancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );

  Widget _fields() => Form(
    key: _form,
    child: Column(
      spacing: BaseSpacing.space12,
      children: [
        _field(StringValue.currentPassword, _current, _requiredPassword),
        _field(
          StringValue.newPassword,
          _next,
          EmployeeAccountController.validatePassword,
        ),
        _field(ManagerAccountStrings.repeatPassword, _repeat, _sameAsNext),
      ],
    ),
  );

  Widget _field(
    String label,
    TextEditingController controller,
    FormFieldValidator<String> validator,
  ) => BaseTextFormField(
    label: label,
    hintText: label,
    controller: controller,
    validator: validator,
    obscureText: true,
    isSensitive: true,
  );

  String? _requiredPassword(String? value) =>
      value == null || value.isEmpty ? StringValue.loginPasswordRequired : null;

  String? _sameAsNext(String? value) =>
      value == _next.text ? null : ManagerAccountStrings.repeatMismatch;

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final accepted = await showBaseConfirm(
      context,
      title: ConfirmStrings.changePasswordTitle,
      icon: Icons.lock_reset_outlined,
      message: ConfirmStrings.signInAgain,
    );
    if (!accepted || !mounted) return;
    await _submit();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.change(_current.text, _next.text);
      if (mounted) Navigator.of(context).pop(true);
    } on BaseErrorResponse catch (e) {
      _error = e.serverMessage ?? e.message ?? StringValue.accountError;
    } catch (_) {
      _error = StringValue.accountError;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
