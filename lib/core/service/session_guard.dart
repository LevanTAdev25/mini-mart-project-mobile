import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/dialog/base_dialog.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';

class SessionGuard extends GetxService {
  SessionGuard(this._authService);

  final AuthService _authService;
  String? _expiringToken;

  bool canUseAccessToken(String token) =>
      token != _expiringToken && _authService.isAccessTokenValid(token);

  bool allowAction() {
    final token = _authService.accessToken;
    if (token == null) return false;
    if (canUseAccessToken(token)) return true;
    requestSignIn(token);
    return false;
  }

  void requestSignIn(String token) {
    if (_expiringToken != null || _authService.accessToken != token) return;
    _expiringToken = token;
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) => _showExpiredDialog(token));
    binding.ensureVisualUpdate();
  }

  Future<void> _showExpiredDialog(String token) async {
    try {
      if (isClosed || _authService.accessToken != token) return;
      final signedOut = await Get.dialog<bool>(
        _buildDialog(token),
        barrierDismissible: false,
      );
      if (!isClosed && signedOut == true) Get.offAllNamed<void>(AppPages.login);
    } finally {
      _expiringToken = null;
    }
  }

  Widget _buildDialog(String token) {
    var signingIn = false;
    var message = StringValue.sessionExpiredMessage;
    return StatefulBuilder(
      builder: (context, setState) => PopScope(
        canPop: false,
        child: BaseDialog(
          title: StringValue.sessionExpiredTitle,
          message: message,
          icon: Icons.lock_clock_outlined,
          actionLabel: StringValue.sessionSignInAgain,
          onAction: signingIn
              ? null
              : () async {
                  if (signingIn) return;
                  setState(() => signingIn = true);
                  final success = await _clearSession(token);
                  if (!context.mounted) return;
                  if (success) {
                    Navigator.of(context).pop(true);
                    return;
                  }
                  setState(() {
                    signingIn = false;
                    message = StringValue.accountLogoutError;
                  });
                },
        ),
      ),
    );
  }

  Future<bool> _clearSession(String token) async {
    if (_authService.accessToken != token) return false;
    try {
      await _authService.clearSession();
      return true;
    } catch (_) {
      return false;
    }
  }
}
