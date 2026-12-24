import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';

/// Displays animated placeholders while reserving the space of the content.
class BaseSkeleton extends StatefulWidget {
  const BaseSkeleton({
    super.key,
    required this.child,
    required this.placeholder,
    this.color = BaseColor.skeletonBase,
    this.highlight = BaseColor.skeletonHighlight,
  });

  final Widget child;
  final Widget placeholder;
  final Color color;
  final Color highlight;

  static Widget block({
    double? width,
    required double height,
    double radius = 6,
  }) {
    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: BaseColor.white,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }

  static Widget heading({double width = 120}) => BaseSkeleton(
    placeholder: Align(
      alignment: AlignmentDirectional.centerStart,
      child: block(width: width, height: 16),
    ),
    child: const SizedBox(height: 22, width: double.infinity),
  );

  static Widget rows({required double height, int count = 3}) {
    const spacing = 12.0;
    return BaseSkeleton(
      placeholder: Column(
        spacing: spacing,
        children: [
          for (var i = 0; i < count; i++)
            SizedBox(
              height: height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  spacing: 12,
                  children: [
                    block(width: 34, height: 34, radius: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 8,
                        children: [
                          block(height: 14),
                          FractionallySizedBox(
                            widthFactor: .6,
                            child: block(height: 10),
                          ),
                        ],
                      ),
                    ),
                    block(width: 42, height: 13),
                  ],
                ),
              ),
            ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: height * count + spacing * (count - 1),
      ),
    );
  }

  @override
  State<BaseSkeleton> createState() => _BaseSkeletonState();
}

class _BaseSkeletonState extends State<BaseSkeleton>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.stop();
      return;
    }
    if (!_animation.isAnimating) _animation.repeat();
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Visibility(
          visible: false,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: widget.child,
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(child: _buildPlaceholder(context)),
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceholder(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return ColorFiltered(
        colorFilter: ColorFilter.mode(widget.color, BlendMode.srcIn),
        child: widget.placeholder,
      );
    }
    return AnimatedBuilder(
      animation: _animation,
      child: widget.placeholder,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) {
          final offset = _animation.value * 4.6;
          return LinearGradient(
            begin: Alignment(offset - 3, -0.25),
            end: Alignment(offset - 1.6, 0.25),
            colors: [widget.color, widget.highlight, widget.color],
          ).createShader(bounds);
        },
        child: child,
      ),
    );
  }
}
