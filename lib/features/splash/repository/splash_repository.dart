import 'package:get/get.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';

class SplashRepository {
  final AuthService _authService;
  SplashRepository(this._authService);
  void checkUser() {
    if (_authService.isLoggedIn) {
      Get.offAndToNamed(AppPages.dashboard);
      return;
    }
    Get.offAndToNamed(AppPages.login);
  }
}
