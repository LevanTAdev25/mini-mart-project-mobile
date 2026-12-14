import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';

class SessionMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final token = Get.find<AuthService>().accessToken;
    if (token == null) return const RouteSettings(name: AppPages.login);
    if (Get.find<SessionGuard>().canUseAccessToken(token)) return null;
    return const RouteSettings(name: AppPages.initial);
  }
}
