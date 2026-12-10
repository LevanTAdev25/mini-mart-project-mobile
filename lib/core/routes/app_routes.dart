import 'package:get/get.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/login/view/login_page.dart';
import 'package:mini_mart_flutter/features/splash/view/splash_page.dart';

class AppRoutes {
  static final String initial = AppPages.initial;
  static final pages = [
    GetPage(name: AppPages.initial, page: () => const SplashPage()),
    GetPage(name: AppPages.login, page: () => const LoginPage()),
  ];
}
