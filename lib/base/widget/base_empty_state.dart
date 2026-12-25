import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';

class BaseEmptyState extends StatelessWidget {
  const BaseEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(BaseSpacing.space12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: BaseSpacing.space8,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: BaseColor.tetCreamTileSurface,
            border: Border.all(color: BaseColor.tetGoldBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.all(BaseSpacing.space12),
            child: Icon(icon, color: BaseColor.tetBurgundy),
          ),
        ),
        Text(
          title,
          textAlign: TextAlign.center,
          style: BaseTextStyles.itemTitle,
        ),
        Text(
          description,
          textAlign: TextAlign.center,
          style: BaseTextStyles.caption.copyWith(color: BaseColor.posMuted),
        ),
      ],
    ),
  );
}
