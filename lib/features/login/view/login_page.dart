import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/button/base_primary_button.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/login/controller/login_controller.dart';
import 'package:mini_mart_flutter/src/string_animation.dart';

class LoginPage extends BaseGetWidget<LoginController> {
  const LoginPage({super.key});

  @override
  Widget buildWidgets() {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: buildLoadingOverlay(_buildPage),
    );
  }

  Widget _buildPage() {
    return BaseWidget(
      appBar: BaseAppBar(title: StringValue.loginTitle, showAccountMenu: false),
      backgroundColor: BaseColor.canvas,
      body: _buildBody(),
      footer: _buildFooter(),
    );
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: BaseSpacing.loginBody,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: BaseSize.loginContentMaxWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildIllustration(),
              const SizedBox(height: BaseSpacing.space13),
              _buildWelcome(),
              const SizedBox(height: BaseSpacing.space12),
              _buildForm(),
              const SizedBox(height: BaseSpacing.space12),
              _buildAccountHelp(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIllustration() {
    return LimitedBox(
      maxHeight: BaseSize.loginIllustrationMaxHeight,
      child: AspectRatio(
        aspectRatio: BaseSize.loginIllustrationAspectRatio,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: BaseColor.limeAccent,
            borderRadius: BorderRadius.circular(BaseSize.radius22),
          ),
          child: Padding(
            padding: BaseSpacing.loginIllustration,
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
            color: BaseColor.primary,
            fontSize: BaseSize.loginEyebrowFont,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: BaseSpacing.space2),
        Text(
          StringValue.loginWelcome,
          style: TextStyle(
            color: BaseColor.ink,
            fontSize: BaseSize.loginTitleFont,
            fontWeight: FontWeight.w800,
            height: BaseSize.loginTitleLineHeight,
            letterSpacing: BaseSize.loginTitleLetterSpacing,
          ),
        ),
        SizedBox(height: BaseSpacing.space4),
        Text(
          StringValue.loginDescription,
          style: TextStyle(
            color: BaseColor.muted,
            fontSize: BaseSize.loginDescriptionFont,
          ),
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
            const SizedBox(height: BaseSpacing.space12),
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
          size: BaseSize.icon16,
        ),
      ),
    );
  }

  Widget _buildAccountHelp() {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: BaseSpacing.loginHelpIcon,
          child: Icon(
            CupertinoIcons.checkmark_shield,
            size: BaseSize.icon13,
            color: BaseColor.muted,
          ),
        ),
        SizedBox(width: BaseSpacing.space6),
        Expanded(
          child: Text(
            StringValue.loginAccountHelp,
            style: TextStyle(
              color: BaseColor.muted,
              fontSize: BaseSize.loginHelpFont,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return ColoredBox(
      color: BaseColor.white,
      child: SafeArea(
        top: false,
        minimum: BaseSpacing.loginFooter,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: BaseSize.loginContentMaxWidth,
            ),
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
      padding: const EdgeInsets.only(bottom: BaseSpacing.space8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, style: TextStyle(color: Get.theme.colorScheme.error)),
          if (message == StringValue.loginConnectionError ||
              message == StringValue.apiServerError)
            TextButton(
              onPressed: controller.checkConnection,
              child: const Text(StringValue.checkServer),
            ),
        ],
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
