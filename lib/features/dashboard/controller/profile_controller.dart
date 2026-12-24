import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';

class ProfileController extends BaseGetxController {
  final _auth = Get.find<AuthService>();
  final failed = false.obs;
  String name = '';
  String username = '';
  String initials = '';
  bool active = false;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    if (isShowLoading.value) return;
    isShowLoading.value = true;
    failed.value = false;
    try {
      final data = await _auth.profile();
      username = (data['username'] as String? ?? '').trim();
      name = (data['fullName'] as String? ?? '').trim();
      if (name.isEmpty) name = username;
      if (name.isEmpty) throw const FormatException();
      active = data['isActive'] == true;
      final parts = name.split(RegExp(r'\s+'));
      initials = [
        parts.first,
        if (parts.length > 1) parts.last,
      ].map((word) => word.characters.first.toUpperCase()).join();
    } catch (_) {
      failed.value = true;
    } finally {
      isShowLoading.value = false;
    }
  }

  String get role => active ? CashierStrings.active : CashierStrings.role;
}
