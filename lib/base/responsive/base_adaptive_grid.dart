import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Equal-width grid that drops columns when tiles would become too narrow.
class BaseAdaptiveGrid extends StatelessWidget {
  const BaseAdaptiveGrid({
    super.key,
    required this.children,
    required this.maxColumns,
    required this.minTileWidth,
    this.runSpacing = 0,
  });

  final List<Widget> children;
  final int maxColumns;

  /// Tile width at the default text size; it grows with the text scale.
  final double minTileWidth;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    final minWidth = MediaQuery.textScalerOf(context).scale(minTileWidth);
    return LayoutBuilder(
      builder: (context, constraints) {
        final fit = constraints.maxWidth ~/ minWidth;
        final columns = math.max(1, math.min(maxColumns, fit));
        return Column(
          spacing: runSpacing,
          children: [
            for (var start = 0; start < children.length; start += columns)
              _buildRow(start, columns),
          ],
        );
      },
    );
  }

  Widget _buildRow(int start, int columns) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = start; index < start + columns; index++)
          Expanded(
            child: index < children.length
                ? children[index]
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}
