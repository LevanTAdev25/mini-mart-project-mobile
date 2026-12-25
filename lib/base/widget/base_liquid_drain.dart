import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mini_mart_flutter/base/widget/base_liquid_fill.dart';

/// Covers the screen with [child], waits for [ready], then drains it away.
class BaseLiquidDrain extends StatefulWidget {
  const BaseLiquidDrain({super.key, required this.child, this.ready});

  static const minHold = Duration(milliseconds: 300);
  static const maxWait = Duration(seconds: 3);
  static const drainDuration = Duration(milliseconds: 1200);

  final Widget child;

  /// Completes once the content underneath has its data. Null: nothing to wait.
  final Future<void> Function()? ready;

  @override
  State<BaseLiquidDrain> createState() => _BaseLiquidDrainState();
}

class _BaseLiquidDrainState extends State<BaseLiquidDrain>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: BaseLiquidDrain.drainDuration,
  );
  late final Animation<double> _level = ReverseAnimation(
    _controller.drive(CurveTween(curve: Curves.easeInOutSine)),
  );

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    // The page underneath must be built before it can be asked for its data.
    await SchedulerBinding.instance.endOfFrame;
    if (!mounted) return;
    await Future.wait([
      Future<void>.delayed(BaseLiquidDrain.minHold),
      _waitReady(),
    ]);
    if (!mounted) return;
    // Let the loaded data be painted while the water still covers it.
    await SchedulerBinding.instance.endOfFrame;
    if (!mounted) return;
    await _controller.forward();
    if (mounted) setState(() {});
  }

  Future<void> _waitReady() async {
    try {
      await widget.ready?.call().timeout(BaseLiquidDrain.maxWait);
    } catch (_) {
      // Slow or failed: reveal the page, which shows its own loading state.
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller.isCompleted) return const SizedBox.shrink();
    return ClipPath(
      clipper: BaseLiquidFill(_level, draining: true),
      child: RepaintBoundary(child: widget.child),
    );
  }
}
