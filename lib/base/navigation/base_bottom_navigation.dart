import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_size.dart';

/// Keeps bottom navigation controls inside the device's safe area.
class BaseBottomNavigation extends StatelessWidget {
  const BaseBottomNavigation({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.maxWidth = BaseSize.dashboardFooterMaxWidth,
  });

  const BaseBottomNavigation.floating({super.key, required this.child})
    : padding = const EdgeInsets.fromLTRB(16, 8, 16, 16),
      maxWidth = BaseSize.dashboardFooterMaxWidth;

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: padding,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: child,
          ),
        ),
      ),
    );
  }
}
