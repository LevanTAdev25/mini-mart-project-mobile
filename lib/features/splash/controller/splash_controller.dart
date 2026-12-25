import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/splash/repository/splash_repository.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class SplashController extends BaseGetxController
    with GetSingleTickerProviderStateMixin {
  static const progressDuration = Duration(milliseconds: 2600);

  final SplashRepository _splashRepository;
  late final AnimationController _progressController;

  SplashController(this._splashRepository);

  late final frameOpacity = _phase(0, 400);
  late final logoFill = _phase(400, 1300);
  late final logoOpacity = _phase(1300, 1550);
  late final glassShine = _phase(1300, 2050);
  late final screenFill = _phase(1800, progressDuration.inMilliseconds);

  Animation<double> _phase(int startMs, int endMs) {
    final total = progressDuration.inMilliseconds;
    final curve = Interval(
      startMs / total,
      endMs / total,
      curve: Curves.easeInOut,
    );
    return progress.drive(CurveTween(curve: curve));
  }

  Animation<double> get progress => _progressController.view;

  @override
  void onInit() {
    super.onInit();
    _progressController = AnimationController(
      vsync: this,
      duration: progressDuration,
      animationBehavior: AnimationBehavior.preserve,
    );
    const SvgAssetLoader(StringIcon.splashTet).loadBytes(null);
    precacheImage(const AssetImage(StringIcon.splashLogo), Get.context!);
    precacheImage(AssetImage(StringIcon.appLogo), Get.context!);
  }

  @override
  void onReady() {
    super.onReady();
    if (isClosed) return;
    _runProgress();
    if (Get.find<AuthService>().accessToken == null) _precacheLoginArt();
  }

  void _precacheLoginArt() {
    final context = Get.context!;
    for (final asset in const [
      StringIcon.hero,
      StringIcon.middle,
      StringIcon.footer,
      StringIcon.loginButton,
      StringIcon.flowers,
      StringIcon.brand,
    ]) {
      precacheImage(AssetImage(asset), context);
    }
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
