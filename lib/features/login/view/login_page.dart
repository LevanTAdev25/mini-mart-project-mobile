import 'dart:math' as math;
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/login/controller/login_controller.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class LoginPage extends BaseGetWidget<LoginController> {
  const LoginPage({super.key});

  @override
  Widget buildWidgets() => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: buildLoadingOverlay(
      () => Builder(
        builder: (context) => Theme(
          data: _theme(context),
          child: Scaffold(
            backgroundColor: BaseColor.loginCanvas,
            body: LayoutBuilder(builder: _layout),
          ),
        ),
      ),
    ),
  );

  Widget _layout(BuildContext context, BoxConstraints bounds) {
    final height = bounds.maxHeight + MediaQuery.viewInsetsOf(context).bottom;
    final scale = math.min(bounds.maxWidth / 390, height / BaseSize.authHeight);
    final top = math.max(46 * scale, MediaQuery.paddingOf(context).top + 6);
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Stack(
        children: [
          Positioned.fill(child: _art(scale)),
          _content(height, top, scale),
        ],
      ),
    );
  }

  Widget _content(double height, double top, double scale) => SafeArea(
    top: false,
    minimum: EdgeInsets.fromLTRB(18, top, 14, 24),
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: math.max(0, height - top - 24)),
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: BaseSize.loginContentMaxWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _badge(),
              SizedBox(height: math.max(12, 310 * scale - top - 42)),
              _form(),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _art(double scale) => Stack(
    fit: StackFit.expand,
    children: [
      Positioned(
        left: 0,
        right: 0,
        top: 320 * scale,
        bottom: 194 * scale,
        child: Image.asset(StringIcon.middle, fit: BoxFit.cover),
      ),
      Positioned(
        top: 18 * scale,
        left: 0,
        right: 0,
        height: 315 * scale,
        child: Image.asset(StringIcon.hero, fit: BoxFit.cover),
      ),
      Positioned(
        bottom: 0,
        left: 0,
        right: 0,
        height: 198 * scale,
        child: Image.asset(StringIcon.footer, fit: BoxFit.cover),
      ),
    ],
  );

  Widget _badge() => Container(
    padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
    decoration: BoxDecoration(
      color: const Color(0xEBFFFFFF),
      border: Border.all(color: const Color(0xFFE2E8F0)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        ClipOval(child: Image.asset(StringIcon.brand, width: 28, height: 28)),
        _brandText(),
      ],
    ),
  );

  Widget _brandText() => const Flexible(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          StringValue.loginBrand,
          style: TextStyle(
            fontSize: 12,
            height: 1.25,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F2A6B),
          ),
        ),
        Text(
          StringValue.loginSubtitle,
          style: TextStyle(
            fontSize: 9,
            height: 1.25,
            fontWeight: FontWeight.w500,
            color: Color(0xFF1D4ED8),
          ),
        ),
      ],
    ),
  );

  ThemeData _theme(BuildContext context) {
    final theme = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: BaseColor.loginBorder),
    );
    return theme.copyWith(
      textTheme: theme.textTheme
          .apply(fontFamily: StringValue.authFont)
          .copyWith(
            bodyMedium: const TextStyle(
              fontFamily: StringValue.authFont,
              height: 1.25,
              letterSpacing: 0,
            ),
          ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BaseColor.loginFill,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIconConstraints: const BoxConstraints.tightFor(
          width: 42,
          height: 18,
        ),
        suffixIconConstraints: const BoxConstraints.tightFor(
          width: 48,
          height: 46,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: BaseColor.loginRed),
        ),
      ),
    );
  }

  Widget _form() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
    decoration: _cardDecoration(),
    child: AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: Form(
        key: controller.formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: BaseSpacing.space14,
          children: [
            const Text(
              StringValue.loginWelcome,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                height: 1.3,
                color: BaseColor.loginInk,
              ),
            ),
            _field(false),
            Obx(() => _field(true)),
            Column(children: [Obx(_buildError), _button()]),
            _notice(),
          ],
        ),
      ),
    ),
  );

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: const Color(0xF5FFFFFF),
    borderRadius: BorderRadius.circular(22),
    border: Border.all(
      color: const Color(0xFFEFE5D8),
      width: 1.5,
      strokeAlign: BorderSide.strokeAlignOutside,
    ),
    boxShadow: const [
      BoxShadow(
        color: Color(0x240F296B),
        offset: Offset(0, 10),
        blurRadius: 28,
      ),
    ],
  );

  Widget _field(bool password) => BaseTextFormField(
    controller: password ? controller.password : controller.username,
    label: password
        ? StringValue.loginPasswordLabel
        : StringValue.loginUsernameLabel,
    hintText: password
        ? StringValue.loginPasswordHint
        : StringValue.loginUsernameHint,
    labelColor: BaseColor.loginLabel,
    labelWeight: FontWeight.w600,
    labelGap: BaseSpacing.space6,
    inputStyle: const TextStyle(
      letterSpacing: 0,
      fontSize: 14,
      height: 1.3,
      color: BaseColor.loginInk,
    ),
    prefixIcon: Padding(
      padding: const EdgeInsets.only(left: 14, right: 10),
      child: Image.asset(password ? StringIcon.lock : StringIcon.user),
    ),
    suffixIcon: password ? _toggle() : null,
    autofillHints: [password ? AutofillHints.password : AutofillHints.username],
    textInputAction: password ? TextInputAction.done : TextInputAction.next,
    obscureText: password && controller.obscurePassword,
    isSensitive: password,
    validator: password
        ? (value) => (value == null || value.isEmpty)
              ? StringValue.loginPasswordRequired
              : null
        : (value) => (value == null || value.trim().isEmpty)
              ? StringValue.loginUsernameRequired
              : null,
    onFieldSubmitted: password ? (_) => _submit() : null,
  );

  Widget _toggle() => BaseButton.action(
    role: BaseButtonRole.icon,
    tooltip: controller.obscurePassword
        ? StringValue.loginShowPassword
        : StringValue.loginHidePassword,
    onPressed: controller.togglePasswordVisibility,
    icon: controller.obscurePassword
        ? Image.asset(StringIcon.eye, width: 18, height: 18)
        : const Icon(CupertinoIcons.eye_slash, size: 18),
  );

  Widget _button() => Padding(
    padding: const EdgeInsets.fromLTRB(5, 2, 5, 0),
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        image: const DecorationImage(
          image: AssetImage(StringIcon.loginButton),
          fit: BoxFit.fill,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x47D94014),
            offset: Offset(0, 6),
            blurRadius: 7,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: 84,
              child: Image.asset(StringIcon.flowers, fit: BoxFit.fill),
            ),
            _submitButton(),
          ],
        ),
      ),
    ),
  );

  Widget _submitButton() => FilledButtonTheme(
    data: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 48),
        padding: const EdgeInsets.only(right: 22),
        textStyle: const TextStyle(
          fontFamily: StringValue.buttonFont,
          fontWeight: FontWeight.bold,
          fontSize: 15.47,
        ),
      ),
    ),
    child: BaseButton.action(
      role: BaseButtonRole.filled,
      onPressed: _submit,
      child: const Text(StringValue.loginButton),
    ),
  );

  Widget _notice() => Container(
    decoration: BoxDecoration(
      color: BaseColor.notice,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFF5D08A)),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: Row(
      spacing: 10,
      children: [
        Image.asset(StringIcon.shield, width: 20, height: 20),
        const Expanded(
          child: Text(
            StringValue.loginAccountHelp,
            style: TextStyle(
              color: BaseColor.loginRed,
              fontSize: 11,
              height: 16 / 11,
            ),
          ),
        ),
      ],
    ),
  );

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
            BaseButton.action(
              role: BaseButtonRole.text,
              onPressed: controller.checkConnection,
              child: const Text(StringValue.checkServer),
            ),
        ],
      ),
    );
  }

  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    controller.login();
  }
}
