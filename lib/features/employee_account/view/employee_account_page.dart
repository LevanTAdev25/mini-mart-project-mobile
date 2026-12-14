import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/button/base_primary_button.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/employee_account/controller/employee_account_controller.dart';
import 'package:mini_mart_flutter/features/employee_account/model/create_employee_request.dart';

class EmployeeAccountPage extends BaseGetWidget<EmployeeAccountController> {
  const EmployeeAccountPage({super.key});

  @override
  Widget buildWidgets() {
    return Builder(
      builder: (context) => buildLoadingOverlay(
        () => PopScope(
          canPop: !controller.isLoadingOverlay.value,
          child: _buildPage(context),
        ),
      ),
    );
  }

  Widget _buildPage(BuildContext context) {
    return BaseWidget(
      backgroundColor: BaseColor.canvas,
      appBar: BaseAppBar(
        title: StringValue.dashboardAccounts,
        showLogo: false,
        showAccountMenu: false,
        centerTitle: false,
        backgroundColor: BaseColor.canvas,
        foregroundColor: BaseColor.ink,
        leading: Padding(
          padding: const EdgeInsets.only(left: BaseSpacing.space12),
          child: Center(
            child: IconButton.filledTonal(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              style: IconButton.styleFrom(
                backgroundColor: BaseColor.paleLavender,
                foregroundColor: BaseColor.ink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(BaseSize.radius13),
                ),
              ),
              onPressed: () => _leavePage(context),
              icon: const Icon(Icons.arrow_back_rounded, size: BaseSize.icon19),
            ),
          ),
        ),
      ),
      body: _buildBody(context),
      footer: _buildFooter(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: BaseSpacing.employeeAccountBody,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: BaseSize.contentMaxWidth),
          child: Form(
            key: controller.formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context),
                const SizedBox(height: BaseSpacing.space14),
                _buildFields(context),
                const SizedBox(height: BaseSpacing.space12),
                _buildRoles(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          StringValue.employeeAccountEyebrow,
          style: text.labelSmall?.copyWith(
            color: BaseColor.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: BaseSpacing.space4),
        Text(
          StringValue.employeeAccountTitle,
          style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: BaseSpacing.space4),
        Text(
          StringValue.employeeAccountDescription,
          style: text.bodyMedium?.copyWith(color: BaseColor.muted),
        ),
      ],
    );
  }

  Widget _buildFields(BuildContext context) {
    return Column(
      children: [
        BaseTextFormField(
          label: StringValue.employeeNameLabel,
          hintText: StringValue.employeeNameHint,
          controller: controller.fullName,
          validator: controller.validateFullName,
          textInputAction: TextInputAction.next,
          keyboardType: TextInputType.name,
        ),
        const SizedBox(height: BaseSpacing.space12),
        BaseTextFormField(
          label: StringValue.loginUsernameLabel,
          hintText: StringValue.employeeUsernameHint,
          controller: controller.username,
          validator: controller.validateUsername,
          textInputAction: TextInputAction.next,
          isSensitive: true,
        ),
        const SizedBox(height: BaseSpacing.space12),
        Obx(() => _buildPasswordField(context, controller.obscurePassword)),
      ],
    );
  }

  Widget _buildPasswordField(BuildContext context, bool obscure) {
    return BaseTextFormField(
      label: StringValue.loginPasswordLabel,
      hintText: StringValue.employeePasswordHint,
      controller: controller.password,
      validator: controller.validatePassword,
      obscureText: obscure,
      isSensitive: true,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _submit(context),
      suffixIcon: IconButton(
        tooltip: obscure
            ? StringValue.loginShowPassword
            : StringValue.loginHidePassword,
        icon: Icon(
          obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: BaseSize.icon19,
        ),
        onPressed: controller.togglePasswordVisibility,
      ),
    );
  }

  Widget _buildRoles(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          StringValue.accountRole,
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: BaseSpacing.space10),
        Obx(() {
          final selected = controller.role;
          return Column(
            children: [
              _buildRoleOption(context, EmployeeRole.cashier, selected),
              const SizedBox(height: BaseSpacing.space12),
              _buildRoleOption(context, EmployeeRole.manager, selected),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildRoleOption(
    BuildContext context,
    EmployeeRole role,
    EmployeeRole selectedRole,
  ) {
    final selected = role == selectedRole;
    final (title, description, icon) = switch (role) {
      EmployeeRole.cashier => (
        StringValue.employeeCashier,
        StringValue.employeeCashierDescription,
        Icons.person_outline_rounded,
      ),
      EmployeeRole.manager => (
        StringValue.employeeManager,
        StringValue.employeeManagerDescription,
        Icons.verified_user_outlined,
      ),
    };
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? BaseColor.lavender : BaseColor.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BaseSize.radius13),
          side: BorderSide(
            color: selected ? BaseColor.primary : BaseColor.outline,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => controller.selectRole(role),
          child: _buildRoleContent(context, title, description, icon, selected),
        ),
      ),
    );
  }

  Widget _buildRoleContent(
    BuildContext context,
    String title,
    String description,
    IconData icon,
    bool selected,
  ) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(BaseSpacing.space8),
      child: Row(
        children: [
          _buildRoleIcon(icon, selected),
          const SizedBox(width: BaseSpacing.space10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: text.labelLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  description,
                  style: text.bodySmall?.copyWith(color: BaseColor.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: BaseSpacing.space8),
          Icon(
            selected ? Icons.check_rounded : Icons.circle_outlined,
            size: BaseSize.icon17,
            color: selected ? BaseColor.primary : BaseColor.muted,
          ),
        ],
      ),
    );
  }

  Widget _buildRoleIcon(IconData icon, bool selected) {
    return Container(
      width: BaseSize.roleIconBox,
      height: BaseSize.roleIconBox,
      decoration: BoxDecoration(
        color: selected ? BaseColor.white : BaseColor.lavender,
        borderRadius: BorderRadius.circular(BaseSize.radius11),
      ),
      child: Icon(icon, size: BaseSize.icon20, color: BaseColor.primary),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Material(
      color: BaseColor.white,
      child: SafeArea(
        top: false,
        minimum: BaseSpacing.employeeAccountFooter,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: BaseSize.contentMaxWidth,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Obx(() => _buildError(context, controller.errorMessage.value)),
                BasePrimaryButton(
                  label: StringValue.employeeAccountSubmit,
                  trailingIcon: Icons.add_rounded,
                  onPressed: () => _submit(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, String? message) {
    if (message == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }

  Future<void> _submit(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final created = await controller.createAccount();
    if (!context.mounted || !created) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text(StringValue.employeeAccountSuccess)),
      );
    _leavePage(context);
  }

  void _leavePage(BuildContext context) {
    if (controller.isLoadingOverlay.value) return;
    if (Navigator.of(context).canPop()) {
      Get.back<void>();
      return;
    }
    Get.offAllNamed<void>(AppPages.dashboard);
  }
}
