import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';

/// Shared spinner: a burgundy arc on a gold ring around a gold dot.
class BaseLoading extends StatelessWidget {
  const BaseLoading({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: BaseSize.loading,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: BaseColor.tetCreamTileSurface,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: BaseColor.tetCardShadow, blurRadius: 12)],
      ),
      child: Padding(
        padding: const EdgeInsets.all(BaseSize.loadingInset),
        child: Stack(
          fit: StackFit.expand,
          alignment: Alignment.center,
          children: [_ring(), _dot()],
        ),
      ),
    ),
  );

  Widget _ring() => CircularProgressIndicator(
    color: color ?? BaseColor.tetBurgundy,
    backgroundColor: BaseColor.tetGoldBorder,
    strokeWidth: 3.5,
    strokeCap: StrokeCap.round,
  );

  Widget _dot() => const Center(
    child: SizedBox.square(
      dimension: BaseSize.loadingDot,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: BaseColor.tetGoldTileBorder,
          shape: BoxShape.circle,
        ),
      ),
    ),
  );
}
