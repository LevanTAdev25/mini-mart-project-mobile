import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/employee_account/model/create_employee_request.dart';
import 'package:mini_mart_flutter/features/employee_account/repository/employee_account_repository.dart';

class EmployeeAccountController extends BaseGetxController {
  EmployeeAccountController(this._repository, {required this.admin});
  final bool admin;

  static const _nameLimit = 100;
  static const _usernameLimit = 50;
  static const _passwordMinimum = 8;
  static const _passwordByteLimit = 72;

  final EmployeeAccountRepository _repository;
  final formKey = GlobalKey<FormState>();
  final fullName = TextEditingController();
  final username = TextEditingController();
  final password = TextEditingController();
  final errorMessage = RxnString();
  final _role = EmployeeRole.cashier.obs;
  final _obscurePassword = true.obs;

  @override
  void onInit() {
    super.onInit();
    loadStaff();
  }

  void resetForm() {
    fullName.clear();
    username.clear();
    password.clear();
    errorMessage.value = null;
    _role.value = EmployeeRole.cashier;
    _obscurePassword.value = true;
  }

  EmployeeRole get role => _role.value;
  bool get obscurePassword => _obscurePassword.value;

  void selectRole(EmployeeRole role) => _role.value = role;
  void togglePasswordVisibility() => _obscurePassword.toggle();

  String? validateFullName(String? value) {
    if ((value?.trim().runes.length ?? 0) > _nameLimit) {
      return StringValue.employeeNameTooLong;
    }
    return null;
  }

  String? validateUsername(String? value) {
    final name = value?.trim() ?? StringValue.empty;
    if (name.isEmpty) return StringValue.loginUsernameRequired;
    if (name.runes.length > _usernameLimit) {
      return StringValue.employeeUsernameTooLong;
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final text = value ?? StringValue.empty;
    if (text.trim().isEmpty) return StringValue.loginPasswordRequired;
    if (text.runes.length < _passwordMinimum) {
      return StringValue.employeePasswordTooShort;
    }
    if (utf8.encode(text).length > _passwordByteLimit) {
      return StringValue.employeePasswordTooLong;
    }
    return null;
  }

  final staff = <Employee>[].obs;
  final staffRole = Rxn<String>(), staffError = RxnString();
  final active = Rxn<bool>();
  final more = false.obs;
  int _page = 0;

  Future<void> loadStaff({bool next = false}) async {
    if (isShowLoading.value || isClosed) return;
    isShowLoading.value = true;
    staffError.value = null;
    if (!next) {
      staff.clear();
      more.value = false;
      _page = 0;
    }
    try {
      final result = await _repository.list(
        _page + 1,
        staffRole.value,
        active.value,
      );
      if (isClosed) return;
      _page++;
      staff.addAll(result.rows);
      more.value = result.more;
    } catch (e) {
      staffError.value = e is BaseErrorResponse
          ? e.message
          : StringValue.loginConnectionError;
    } finally {
      isShowLoading.value = false;
    }
  }

  Future<void> updateEmployee(
    Employee user,
    String name,
    String role,
    bool enabled,
  ) async {
    if (!admin) throw const FormatException();
    await _repository.update(user, name, role, enabled);
    await loadStaff();
  }

  Future<void> reset(Employee user, String value) async {
    if (!admin) throw const FormatException();
    await _repository.reset(user, value);
  }

  Future<bool> createAccount() async {
    if (!admin || isClosed || isLoadingOverlay.value) return false;
    errorMessage.value = null;
    if (formKey.currentState?.validate() != true) return false;

    isLoadingOverlay.value = true;
    try {
      final name = fullName.text.trim();
      await _repository.create(
        CreateEmployeeRequest(
          username: username.text.trim(),
          password: password.text,
          role: role,
          fullName: name.isEmpty ? null : name,
        ),
      );
      return !isClosed;
    } on BaseErrorResponse catch (error) {
      _showError(
        error.statusCode == 409
            ? StringValue.employeeUsernameTaken
            : error.message ?? StringValue.employeeAccountFailure,
      );
    } on DioException {
      _showError(StringValue.loginConnectionError);
    } catch (_) {
      _showError(StringValue.employeeAccountFailure);
    } finally {
      if (!isClosed) isLoadingOverlay.value = false;
    }
    return false;
  }

  void _showError(String message) {
    if (!isClosed) errorMessage.value = message;
  }

  @override
  void onClose() {
    fullName.dispose();
    username.dispose();
    password.dispose();
    super.onClose();
  }
}
