import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mini_mart_flutter/base/button/base_primary_button.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
import 'package:mini_mart_flutter/core/theme/app_theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static const _maxContentWidth = 420.0;
  static const _horizontalPadding = 22.0;

  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppTheme.canvas,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(child: _buildBody()),
              _buildFooter(),
            ],
          ),
        ),
      ),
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
            child: Image.asset(
              'assets/images/login_mascot.png',
              excludeFromSemantics: true,
              fit: BoxFit.contain,
            ),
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
          'SỔ TAY CỬA HÀNG',
          style: TextStyle(
            color: AppTheme.primary,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 2),
        Text(
          'Chào bạn!',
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
          'Đăng nhập để bắt đầu ngày làm việc.',
          style: TextStyle(color: AppTheme.muted, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            BaseTextFormField(
              label: 'Tên đăng nhập',
              hintText: 'Nhập tên đăng nhập',
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Vui lòng nhập tên đăng nhập.'
                  : null,
            ),
            const SizedBox(height: 12),
            _buildPasswordField(),
          ],
        ),
      ),
    );
  }

  Widget _buildPasswordField() {
    return BaseTextFormField(
      label: 'Mật khẩu',
      hintText: 'Nhập mật khẩu',
      autofillHints: const [AutofillHints.password],
      textInputAction: TextInputAction.done,
      obscureText: _obscurePassword,
      isSensitive: true,
      validator: (value) =>
          (value == null || value.isEmpty) ? 'Vui lòng nhập mật khẩu.' : null,
      onFieldSubmitted: (_) => _submit(),
      suffixIcon: IconButton(
        tooltip: _obscurePassword ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
        icon: Icon(
          _obscurePassword ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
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
            'Chưa có tài khoản? Hỏi quản trị viên.',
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
            child: BasePrimaryButton(
              label: 'Đăng nhập',
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: _submit,
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Tính năng đăng nhập chưa được kết nối.')),
      );
  }
}
