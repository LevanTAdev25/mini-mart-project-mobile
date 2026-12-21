import 'package:get/get.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';

class SplashRepository {
  final AuthService _authService;
  final SessionGuard _sessionGuard;

  SplashRepository(this._authService, this._sessionGuard);

  Future<void> checkUser() async {
    if (_authService.accessToken == null) {
      Get.offAndToNamed(AppPages.login);
      return;
    }
    if (await _sessionGuard.verifySession() &&
        Get.currentRoute == AppPages.initial) {
      Get.offAndToNamed(AppPages.dashboard);
    }
  }
}
