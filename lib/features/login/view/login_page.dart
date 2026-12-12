import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';
import 'package:mini_mart_flutter/base/button/base_primary_button.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/theme/app_theme.dart';
import 'package:mini_mart_flutter/features/login/controller/login_controller.dart';
import 'package:mini_mart_flutter/src/string_animation.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class LoginPage extends BaseGetWidget<LoginController> {
  const LoginPage({super.key});

  static const _maxContentWidth = 420.0;
  static const _horizontalPadding = 22.0;

  @override
  Widget buildWidgets() {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: buildLoadingOverlay(_buildPage),
    );
  }

  Widget _buildPage() {
    return BaseWidget(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              StringIcon.appLogo,
              height: 24,
              width: 24,
              fit: BoxFit.contain,
            ),
            SizedBox(width: 10),
            Text(StringValue.loginTitle),
          ],
        ),
        centerTitle: true,
      ),
      backgroundColor: AppTheme.canvas,
      body: _buildBody(),
      footer: _buildFooter(),
    );
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        _horizontalPadding,
        11,
        _horizontalPadding,
        20,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildIllustration(),
              const SizedBox(height: 13),
              _buildWelcome(),
              const SizedBox(height: 12),
              _buildForm(),
              const SizedBox(height: 12),
              _buildAccountHelp(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIllustration() {
    return LimitedBox(
      maxHeight: 220,
      child: AspectRatio(
        aspectRatio: 287 / 199,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFE4F5BF),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 22),
            child: _buildAnimation(),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcome() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          StringValue.loginStoreHandbook,
          style: TextStyle(
            color: AppTheme.primary,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 2),
        Text(
          StringValue.loginWelcome,
          style: TextStyle(
            color: AppTheme.ink,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            height: 1.18,
            letterSpacing: -0.5,
          ),
        ),
        SizedBox(height: 4),
        Text(
          StringValue.loginDescription,
          style: TextStyle(color: AppTheme.muted, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: Form(
        key: controller.formKey,
        child: Column(
          children: [
            BaseTextFormField(
              controller: controller.username,
              label: StringValue.loginUsernameLabel,
              hintText: StringValue.loginUsernameHint,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? StringValue.loginUsernameRequired
                  : null,
            ),
            const SizedBox(height: 12),
            Obx(() => _buildPasswordField(controller.obscurePassword)),
          ],
        ),
      ),
    );
  }

  Widget _buildPasswordField(bool obscurePassword) {
    return BaseTextFormField(
      controller: controller.password,
      label: StringValue.loginPasswordLabel,
      hintText: StringValue.loginPasswordHint,
      autofillHints: const [AutofillHints.password],
      textInputAction: TextInputAction.done,
      obscureText: obscurePassword,
      isSensitive: true,
      validator: (value) => (value == null || value.isEmpty)
          ? StringValue.loginPasswordRequired
          : null,
      onFieldSubmitted: (_) => _submit(),
      suffixIcon: IconButton(
        tooltip: obscurePassword
            ? StringValue.loginShowPassword
            : StringValue.loginHidePassword,
        onPressed: controller.togglePasswordVisibility,
        icon: Icon(
          obscurePassword ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
          size: 16,
        ),
      ),
    );
  }

  Widget _buildAccountHelp() {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            CupertinoIcons.checkmark_shield,
            size: 13,
            color: AppTheme.muted,
          ),
        ),
        SizedBox(width: 6),
        Expanded(
          child: Text(
            StringValue.loginAccountHelp,
            style: TextStyle(color: AppTheme.muted, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return ColoredBox(
      color: Colors.white,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(
          _horizontalPadding,
          12,
          _horizontalPadding,
          12,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Obx(_buildError),
                BasePrimaryButton(
                  label: StringValue.loginButton,
                  trailingIcon: Icons.arrow_forward_rounded,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildError() {
    final message = controller.errorMessage.value;
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        message,
        style: TextStyle(color: Get.theme.colorScheme.error),
      ),
    );
  }

  Widget _buildAnimation() {
    return Lottie.asset(StringAnimation.login.ecommerce);
  }

  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    controller.login();
  }
}
