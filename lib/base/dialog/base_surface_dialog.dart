import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';

/// White rounded dialog shell of the Manager V2 design.
class BaseSurfaceDialog extends StatelessWidget {
  const BaseSurfaceDialog({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: BaseColor.white,
    insetPadding: const EdgeInsets.all(BaseSpacing.space24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 342),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: BaseSpacing.space12,
          children: children,
        ),
      ),
    ),
  );
}

/// A secondary and a main action, stacked when there is not enough room.
class BaseDialogActions extends StatelessWidget {
  const BaseDialogActions({
    super.key,
    required this.secondary,
    required this.primary,
  });

  final Widget secondary, primary;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < MediaQuery.textScalerOf(context).scale(230)) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: BaseSpacing.space10,
          children: [secondary, primary],
        );
      }
      return Row(
        spacing: BaseSpacing.space10,
        children: [
          Expanded(flex: 2, child: secondary),
          Expanded(flex: 3, child: primary),
        ],
      );
    },
  );
}
