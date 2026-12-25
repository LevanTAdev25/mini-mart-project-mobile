import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/core/service/network_status_service.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/dialog/base_dialog.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/dashboard/model/dashboard_access.dart';

class SessionGuard extends GetxService with WidgetsBindingObserver {
  SessionGuard(this._authService);

  final AuthService _authService;
  String? _expiringToken;

  Future<bool>? _checking;
  final checking = false.obs;

  @override
  void onInit() {
    super.onInit();
    _authService.onRefreshDue = _refreshEarly;
  }

  Future<void> _refreshEarly(String token) async {
    if (isClosed || isExpiring(token) || _checking != null) return;
    try {
      await refreshOrSignIn(BaseApi().dio, token);
    } on DioException {
      // Keep a usable token on transient errors. The next request can retry.
    } on FormatException {
      // refreshOrSignIn already requested a new login.
    }
  }

  bool isExpiring(String token) => token == _expiringToken;

  bool canUseAccessToken(String token) =>
      !isExpiring(token) && _authService.isAccessTokenValid(token);

  bool allowAction() {
    final token = _authService.accessToken;
    if (token == null || isExpiring(token)) return false;
    if (canUseAccessToken(token)) return true;
    verifySession();
    return false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _authService.onRefreshDue = null;
      _authService.cancelRefresh();
      return;
    }
    _authService.onRefreshDue = _refreshEarly;
    if (Get.currentRoute != AppPages.initial) verifySession();
  }

  @override
  void onClose() {
    _authService.onRefreshDue = null;
    _authService.cancelRefresh();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  Future<bool> verifySession() {
    final token = _authService.accessToken;
    if (token == null || isExpiring(token)) return Future.value(false);
    if (canUseAccessToken(token)) {
      _authService.scheduleRefresh();
      return Future.value(true);
    }
    if (!_authService.canRefresh) {
      requestSignIn(token);
      return Future.value(false);
    }
    return _checking ??= _verify(token).whenComplete(() => _checking = null);
  }

  Future<bool> _verify(String token) async {
    final generation = _authService.generation;
    while (!isClosed &&
        generation == _authService.generation &&
        !isExpiring(token)) {
      final recovery = Get.isRegistered<NetworkStatusService>()
          ? Get.find<NetworkStatusService>().recovery
          : null;
      final attempt = recovery?.value;
      checking.value = true;
      try {
        await refreshOrSignIn(BaseApi().dio, token);
        final current = _authService.accessToken;
        return !isClosed &&
            generation == _authService.generation &&
            current != null &&
            canUseAccessToken(current);
      } on FormatException {
        return false;
      } catch (error) {
        if (isClosed ||
            isExpiring(token) ||
            _authService.accessToken != token) {
          return false;
        }
        checking.value = false;
        if (!await _retry(error, recovery, attempt)) return false;
      } finally {
        checking.value = false;
      }
    }
    return false;
  }

  bool get _isCashier =>
      DashboardAccess.fromRole(_authService.getToken()?.user?.role) ==
      DashboardAccess.cashier;

  /// A timeout means a slow server; only a failed connection means offline.
  (String, String, IconData) _problem(Object error) {
    final dio = error is DioException ? error : null;
    if (dio?.response?.statusCode == 429) {
      return (
        StringValue.rateLimitTitle,
        StringValue.apiRateLimit,
        Icons.hourglass_top_rounded,
      );
    }
    if (dio?.type == DioExceptionType.connectionError) {
      return (
        StringValue.connectionLostTitle,
        StringValue.loginConnectionError,
        Icons.wifi_off_rounded,
      );
    }
    return (
      StringValue.serverNotReadyTitle,
      StringValue.serverNotReadyMessage,
      Icons.cloud_off_rounded,
    );
  }

  Future<bool> _retry(
    Object error,
    ValueNotifier<int>? recovery,
    int? attempt,
  ) async {
    final status = error is DioException ? error.response?.statusCode : null;
    final (title, message, icon) = _problem(error);
    final dialog = PopScope<bool>(
      canPop: false,
      child: BaseDialog(
        cashier: true,
        title: title,
        message: message,
        icon: icon,
        actionLabel: StringValue.dashboardRetry,
        onAction: () => Get.back(result: true),
      ),
    );
    if (status != null || recovery == null) {
      return await Get.dialog<bool>(dialog, barrierDismissible: false) ?? false;
    }
    if (attempt != recovery.value) return true;
    return await Get.dialog<bool>(
          ValueListenableBuilder<int>(
            valueListenable: recovery,
            child: dialog,
            builder: (context, current, child) {
              if (attempt != current) _resumeRetry(context);
              return child!;
            },
          ),
          barrierDismissible: false,
        ) ??
        false;
  }

  void _resumeRetry(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(true);
      }
    });
  }

  Future<void> refreshOrSignIn(Dio dio, String token) async {
    try {
      await _authService.refresh(dio);
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) requestSignIn(token);
      rethrow;
    } on FormatException {
      requestSignIn(token);
      rethrow;
    }
  }

  void requestSignIn(String token) {
    if (_expiringToken != null || _authService.accessToken != token) return;
    _authService.cancelRefresh();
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
    final cashier = _isCashier;
    var signingIn = false;
    var message = StringValue.sessionExpiredMessage;
    return StatefulBuilder(
      builder: (context, setState) => PopScope(
        canPop: false,
        child: BaseDialog(
          cashier: cashier,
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
