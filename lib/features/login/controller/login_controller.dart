import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/login/model/login_request.dart';
import 'package:mini_mart_flutter/features/login/repository/login_repository.dart';

class LoginController extends BaseGetxController {
  LoginController(this._repository, this._authService);

  final LoginRepository _repository;
  final AuthService _authService;
  final username = TextEditingController();
  final password = TextEditingController();
  final errorMessage = RxnString();
  final formKey = GlobalKey<FormState>();
  final _obscurePassword = true.obs;

  bool get obscurePassword => _obscurePassword.value;

  @override
  void onReady() {
    super.onReady();
    if (isClosed || Get.arguments != CashierStrings.passwordChanged) return;
    Get.rawSnackbar(
      message: CashierStrings.passwordChanged,
      backgroundColor: BaseColor.posGreen,
      duration: const Duration(seconds: 4),
    );
  }

  void togglePasswordVisibility() => _obscurePassword.toggle();

  bool validateForm() => formKey.currentState?.validate() ?? false;

  Future<void> checkConnection() async {
    if (isClosed || isLoadingOverlay.value) return;
    isLoadingOverlay.value = true;
    try {
      final ok = await _repository.healthy();
      if (isClosed) return;
      errorMessage.value = ok ? null : StringValue.apiServerError;
      if (ok) Get.rawSnackbar(message: StringValue.serverReady);
    } on BaseErrorResponse {
      if (!isClosed) errorMessage.value = StringValue.apiServerError;
    } catch (_) {
      if (!isClosed) errorMessage.value = StringValue.loginConnectionError;
    } finally {
      isLoadingOverlay.value = false;
    }
  }

  Future<void> login() async {
    if (isClosed || isLoadingOverlay.value) return;
    errorMessage.value = null;
    if (!validateForm()) return;

    isLoadingOverlay.value = true;
    try {
      final credentials = LoginModel(
        username: username.text.trim(),
        password: password.text,
      );
      final session = await _repository.login(credentials);
      if (isClosed) return;
      await _authService.saveSession(session);
    } on BaseErrorResponse catch (error) {
      errorMessage.value =
          error.serverMessage ??
          (error.statusCode == 401
              ? StringValue.loginInvalidCredentials
              : error.message ?? StringValue.loginFailure);
      return;
    } on DioException {
      errorMessage.value = StringValue.loginConnectionError;
      return;
    } catch (_) {
      errorMessage.value = StringValue.loginFailure;
      return;
    } finally {
      isLoadingOverlay.value = false;
    }
    if (!isClosed) Get.offAllNamed(AppPages.dashboard);
  }

  @override
  void onClose() {
    username.dispose();
    password.dispose();
    super.onClose();
  }
}
