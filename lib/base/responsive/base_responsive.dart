import 'package:flutter/widgets.dart';

/// Screen breakpoints and text scaling rules shared by every screen.
abstract final class BaseResponsive {
  static const compactWidth = 360.0;
  static const maxTextScale = 1.3;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compactWidth;

  /// Stops very large system fonts from breaking fixed layouts.
  static Widget clampTextScale(Widget child) =>
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: maxTextScale,
        child: child,
      );
}
