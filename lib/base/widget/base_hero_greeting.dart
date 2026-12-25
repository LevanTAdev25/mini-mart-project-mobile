import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/manager_home_strings.dart';
import 'package:mini_mart_flutter/const/manager_home_text_styles.dart';

/// Avatar, greeting and name shown on a hero header.
class BaseHeroGreeting extends StatelessWidget {
  const BaseHeroGreeting({
    super.key,
    required this.initials,
    required this.name,
    this.badge,
    this.avatarOverlay,
    this.trailing,
  });

  final String initials;
  final String name;
  final String? badge;

  /// Sits on top of the avatar, such as an invisible account menu.
  final Widget? avatarOverlay;
  final Widget? trailing;

  /// Same height on every home page, with or without a trailing button.
  static const minHeight = 48.0;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: minHeight),
    child: _row(),
  );

  Widget _row() => Row(
    spacing: BaseSpacing.space12,
    children: [
      Stack(alignment: Alignment.center, children: [_avatar(), ?avatarOverlay]),
      Expanded(child: _identity()),
      ?trailing,
    ],
  );

  Widget _avatar() => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: BaseColor.tetGlassBorder, width: 1.5),
    ),
    child: CircleAvatar(
      radius: 22,
      backgroundColor: BaseColor.tetGlassOverlay,
      child: Text(initials, style: ManagerHomeTextStyles.avatar),
    ),
  );

  Widget _identity() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: BaseSpacing.space2,
    children: [
      const Text(
        ManagerHomeStrings.greeting,
        style: ManagerHomeTextStyles.greeting,
      ),
      Row(
        spacing: BaseSpacing.space8,
        children: [
          Flexible(
            child: BaseFitText(name, style: ManagerHomeTextStyles.managerName),
          ),
          if (badge case final label?) _badge(label),
        ],
      ),
    ],
  );

  Widget _badge(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: const ShapeDecoration(
      color: BaseColor.tetGlassOverlay,
      shape: StadiumBorder(),
    ),
    child: Text(label, style: ManagerHomeTextStyles.roleBadge),
  );
}
