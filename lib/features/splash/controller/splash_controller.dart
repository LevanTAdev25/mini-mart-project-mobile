import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/features/splash/repository/splash_repository.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class SplashController extends BaseGetxController
    with GetSingleTickerProviderStateMixin {
  static const progressDuration = Duration(seconds: 2);

  final SplashRepository _splashRepository;
  late final AnimationController _progressController;

  SplashController(this._splashRepository);

  Animation<double> get progress => _progressController.view;

  @override
  void onInit() {
    super.onInit();
    _progressController = AnimationController(
      vsync: this,
      duration: progressDuration,
      animationBehavior: AnimationBehavior.preserve,
    );
    precacheImage(AssetImage(StringIcon.appLogo), Get.context!);
  }

  @override
  void onReady() {
    super.onReady();
    if (isClosed) return;
    _runProgress();
  }

  Future<void> _runProgress() async {
    try {
      await _progressController.forward().orCancel;
    } on TickerCanceled {
      return;
    }

    await SchedulerBinding.instance.endOfFrame;
    if (isClosed) return;
    _splashRepository.checkUser();
  }

  @override
  void onClose() {
    _progressController.dispose();
    super.onClose();
  }
}
