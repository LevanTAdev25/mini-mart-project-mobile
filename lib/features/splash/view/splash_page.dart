import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/splash/controller/splash_controller.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class SplashPage extends BaseGetWidget<SplashController> {
  const SplashPage({super.key});

  @override
  Widget buildWidgets() => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: BaseColor.loginRed,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(StringIcon.splashBackground, fit: BoxFit.cover),
          SafeArea(
            top: false,
            bottom: false,
            child: LayoutBuilder(builder: _content),
          ),
        ],
      ),
    ),
  );

  Widget _content(BuildContext context, BoxConstraints bounds) {
    final height = bounds.maxHeight;
    return DefaultTextStyle(
      style: const TextStyle(fontFamily: StringValue.authFont, height: 1.25),
      child: Column(
        children: [
          SizedBox(height: height * 304 / BaseSize.authHeight),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topCenter,
              child: _brand(),
            ),
          ),
          SizedBox(
            height: height * 196 / BaseSize.authHeight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topCenter,
              child: _footer(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _brand() => Column(
    spacing: 14,
    children: [
      _logo(),
      const Text(
        StringValue.splashBrand,
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: BaseColor.splashCream,
        ),
      ),
      const Text(
        StringValue.splashSlogan,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: BaseColor.splashGold,
        ),
      ),
    ],
  );

  Widget _footer() => Column(
    spacing: 10,
    children: [
      SizedBox(
        width: BaseSize.splashProgressWidth,
        child: AnimatedBuilder(
          animation: controller.progress,
          builder: (_, child) => LinearProgressIndicator(
            value: controller.progress.value,
            minHeight: 4,
            borderRadius: BorderRadius.circular(2),
            color: BaseColor.splashProgress,
            backgroundColor: BaseColor.splashTrack,
          ),
        ),
      ),
      const Text(
        StringValue.splashChecking,
        style: TextStyle(fontSize: 11, color: BaseColor.notice),
      ),
      const Text(
        StringValue.splashVersion,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: Color(0xCCFDE68A),
        ),
      ),
    ],
  );
  Widget _logo() => Container(
    width: 104,
    height: 104,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: BaseColor.splashCream,
      border: Border.all(color: BaseColor.splashGold, width: 2),
      borderRadius: BorderRadius.circular(28),
      boxShadow: const [
        BoxShadow(
          color: Color(0x7340050A),
          offset: Offset(0, 10),
          blurRadius: 26,
        ),
      ],
    ),
    child: Image.asset(
      StringIcon.splashLogo,
      width: BaseSize.splashLogo,
      height: BaseSize.splashLogo,
    ),
  );
}
