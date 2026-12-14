import 'package:get/get.dart';
import 'package:mini_mart_flutter/features/splash/controller/splash_controller.dart';
import 'package:mini_mart_flutter/features/splash/repository/splash_repository.dart';

class SplashBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SplashRepository>(
      () => SplashRepository(Get.find(), Get.find()),
    );
    Get.put<SplashController>(SplashController(Get.find()));
  }
}
