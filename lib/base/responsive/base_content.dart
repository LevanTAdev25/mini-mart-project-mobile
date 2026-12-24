import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/responsive/base_responsive.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';

/// Centers screen content, limits its width and narrows margins on small phones.
class BaseContent extends StatelessWidget {
  const BaseContent({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final margin = BaseResponsive.isCompact(context)
        ? BaseSpacing.space12
        : BaseSpacing.space16;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: BaseSize.contentMaxWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: margin),
          child: child,
        ),
      ),
    );
  }
}
