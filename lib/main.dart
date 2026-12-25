import 'package:mini_mart_flutter/base/widget/base_loading.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/base/widget/base_network_banner.dart';
import 'package:mini_mart_flutter/core/service/network_status_service.dart';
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
  Get.put(NetworkStatusService(BaseApi().dio), permanent: true);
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
      builder: _appContent,
      routingCallback: (routing) {
        if (routing?.current == AppPages.dashboard && routing?.isBack == true) {
          Get.find<SessionGuard>().allowAction();
        }
      },
    );
  }

  Widget _appContent(BuildContext context, Widget? child) {
    final guard = Get.find<SessionGuard>();
    final network = Get.isRegistered<NetworkStatusService>()
        ? Get.find<NetworkStatusService>()
        : null;
    return BaseResponsive.clampTextScale(
      Stack(
        children: [
          ?child,
          Obx(() {
            if (!guard.checking.value) return const SizedBox.shrink();
            return const Stack(
              children: [
                ModalBarrier(dismissible: false),
                Center(child: BaseLoading()),
              ],
            );
          }),
          if (network != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: BaseNetworkBanner(network),
            ),
        ],
      ),
    );
  }
}
