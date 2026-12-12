import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/splash/controller/splash_controller.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class SplashPage extends BaseGetWidget<SplashController> {
  const SplashPage({super.key});

  static const double _progressWidth = 160;

  @override
  Widget buildWidgets() {
    return _buildBody(Get.context!);
  }

  Widget _buildBody(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.headlineSmall;
    final progress = controller.progress;

    return SafeArea(
      child: Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(StringIcon.appLogo, width: 96, height: 96),
              const SizedBox(height: 12),
              Text(StringValue.splashTitle, style: titleStyle),
              const SizedBox(height: 16),
              SizedBox(
                width: _progressWidth,
                child: AnimatedBuilder(
                  animation: progress,
                  builder: (context, child) =>
                      LinearProgressIndicator(value: progress.value),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
