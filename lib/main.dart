import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mini_mart_flutter/base/responsive/base_responsive.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/routes/app_routes.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';
import 'package:mini_mart_flutter/core/theme/app_theme.dart';
import 'package:mini_mart_flutter/features/login/model/login_response.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(LoginResponseAdapter());
  Hive.registerAdapter(UserAdapter());
  final authService = await Get.putAsync(() => AuthService().init());
  registerSessionGuard(authService);
  runApp(const MyApp());
}

void registerSessionGuard(AuthService authService) {
  final guard = Get.put<SessionGuard>(SessionGuard(authService));
  WidgetsBinding.instance.addObserver(guard);
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.initial,
      getPages: AppRoutes.pages,
      builder: (context, child) {
        final guard = Get.find<SessionGuard>();
        return BaseResponsive.clampTextScale(
          Obx(
            () => Stack(
              children: [
                ?child,
                if (guard.checking.value) ...[
                  const ModalBarrier(dismissible: false),
                  const Center(child: CircularProgressIndicator()),
                ],
              ],
            ),
          ),
        );
      },
      routingCallback: (routing) {
        if (routing?.current == AppPages.dashboard && routing?.isBack == true) {
          Get.find<SessionGuard>().allowAction();
        }
      },
    );
  }
}
