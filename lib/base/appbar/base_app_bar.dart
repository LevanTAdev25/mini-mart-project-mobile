import 'package:flutter/material.dart';

/// A reusable Material app bar with a text title and theme-based defaults.
class BaseAppBar extends AppBar {
  BaseAppBar({
    super.key,
    required String title,
    super.leading,
    super.automaticallyImplyLeading,
    super.actions,
    super.bottom,
    super.flexibleSpace,
    super.centerTitle,
    super.backgroundColor,
    super.foregroundColor,
    super.elevation,
    super.toolbarHeight,
  }) : super(title: Text(title));
}
