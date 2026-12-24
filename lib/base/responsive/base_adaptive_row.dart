import 'package:flutter/widgets.dart';

/// Lays children side by side, or stacked when there is not enough room.
class BaseAdaptiveRow extends StatelessWidget {
  const BaseAdaptiveRow({
    super.key,
    required this.children,
    required this.minWidth,
    this.spacing = 0,
  });

  final List<Widget> children;

  /// Width needed side by side at the default text size; grows with it.
  final double minWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final needed = MediaQuery.textScalerOf(context).scale(minWidth);
      if (constraints.maxWidth < needed) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: spacing,
          children: children,
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: spacing,
        children: [for (final child in children) Expanded(child: child)],
      );
    },
  );
}
