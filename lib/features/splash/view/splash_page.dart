import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mini_mart_flutter/base/responsive/base_content.dart';
import 'package:mini_mart_flutter/base/widget/base_liquid_fill.dart';
import 'package:mini_mart_flutter/base/widget/base_liquid_glass.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/splash/controller/splash_controller.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class SplashPage extends BaseGetWidget<SplashController> {
  const SplashPage({super.key});

  static final background = SvgPicture.asset(
    StringIcon.splashTet,
    fit: BoxFit.cover,
    excludeFromSemantics: true,
  );

  @override
  Widget buildWidgets() => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: Scaffold(
      backgroundColor: BaseColor.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          BaseContent(child: _logo()),
          ClipPath(
            clipper: BaseLiquidFill(controller.screenFill),
            child: background,
          ),
        ],
      ),
    ),
  );

  Widget _logo() {
    final radius = BorderRadius.circular(BaseSize.splashRadius);
    return FadeTransition(
      opacity: controller.frameOpacity,
      child: SizedBox.square(
        dimension: BaseSize.splashLogo,
        child: BaseLiquidGlass(
          radius: radius,
          shine: controller.glassShine,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipPath(
                clipper: BaseLiquidFill(controller.logoFill),
                child: const ColoredBox(color: BaseColor.splashFill),
              ),
              FadeTransition(
                opacity: controller.logoOpacity,
                child: Image.asset(
                  StringIcon.splashLogo,
                  semanticLabel: StringValue.splashBrand,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
