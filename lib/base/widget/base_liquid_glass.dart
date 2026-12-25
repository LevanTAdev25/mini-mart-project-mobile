import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';

class BaseLiquidGlass extends StatelessWidget {
  const BaseLiquidGlass({
    super.key,
    required this.radius,
    required this.shine,
    required this.child,
  });

  final BorderRadius radius;
  final Animation<double> shine;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: radius,
      color: BaseColor.tetGlassOverlay,
      boxShadow: const [
        BoxShadow(
          color: BaseColor.glassShadow,
          blurRadius: BaseSize.glassShadowBlur,
          offset: Offset(0, BaseSize.glassShadowOffset),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: radius,
      child: Stack(
        fit: StackFit.expand,
        children: [child, _reflection(), _rim()],
      ),
    ),
  );

  Widget _reflection() => SlideTransition(
    position: shine.drive(
      Tween(begin: const Offset(-1, 0), end: const Offset(1, 0)),
    ),
    child: const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-1, -0.45),
          end: Alignment(1, 0.45),
          colors: [
            BaseColor.glassClear,
            BaseColor.glassHighlight,
            BaseColor.glassClear,
          ],
          stops: [0.27, 0.48, 0.64],
        ),
      ),
    ),
  );

  Widget _rim() => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: radius,
      border: Border.all(
        color: BaseColor.tetGlassBorder,
        width: BaseSize.glassBorder,
      ),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          BaseColor.tetGlassBorder,
          BaseColor.tetGlassOverlay,
          BaseColor.glassClear,
          BaseColor.glassShade,
          BaseColor.glassHighlight,
        ],
        stops: [0, 0.16, 0.42, 0.83, 1],
      ),
    ),
  );
}
