import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';

/// Icon tile, title and subtitle row used by account and staff lists.
class ManagerLinkRow extends StatelessWidget {
  const ManagerLinkRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title, subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tap = onTap;
    if (tap == null) return _content();
    return BaseButton.decorated(
      onPressed: tap,
      height: 72,
      targetHeight: 72,
      width: double.infinity,
      child: _content(),
    );
  }

  Widget _content() => Padding(
    padding: const EdgeInsets.symmetric(vertical: BaseSpacing.space12),
    child: Row(
      spacing: BaseSpacing.space12,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: BaseColor.tetCreamSurface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: BaseColor.tetBurgundy),
        ),
        Expanded(child: _texts()),
        ?trailing,
        if (onTap != null)
          const Icon(Icons.chevron_right, color: BaseColor.tetMuted),
      ],
    ),
  );

  Widget _texts() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: BaseTextStyles.itemTitle),
      Text(subtitle, style: BaseTextStyles.caption),
    ],
  );
}
