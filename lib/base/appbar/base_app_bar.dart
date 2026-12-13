import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/appbar/base_account_menu.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

/// Shared app bar with the store logo and a single-line screen title.
class BaseAppBar extends AppBar {
  BaseAppBar({
    super.key,
    required String title,
    bool showLogo = true,
    bool showAccountMenu = true,
    super.leading,
    super.automaticallyImplyLeading,
    List<Widget>? actions,
    super.bottom,
    super.flexibleSpace,
    super.centerTitle,
    super.backgroundColor,
    super.foregroundColor,
    super.elevation,
    super.toolbarHeight,
  }) : super(
         title: _buildTitle(title, showLogo: showLogo),
         actions: showAccountMenu
             ? [...?actions, const BaseAccountMenu()]
             : actions,
       );

  static Widget _buildTitle(String title, {required bool showLogo}) {
    final label = Text(title, maxLines: 1, overflow: TextOverflow.ellipsis);
    if (!showLogo) return label;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          StringIcon.appLogo,
          height: 24,
          width: 24,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 10),
        Flexible(child: label),
      ],
    );
  }
}
