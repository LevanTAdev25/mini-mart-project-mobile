import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/appbar/base_account_menu.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_font.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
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
    super.toolbarHeight,
  }) : super(
         centerTitle: false,
         backgroundColor: BaseColor.canvas,
         foregroundColor: BaseColor.ink,
         elevation: 0,
         scrolledUnderElevation: 0,
         surfaceTintColor: BaseColor.transparent,
         titleTextStyle: const TextStyle(
           fontFamily: BaseFont.family,
           color: BaseColor.ink,
           fontSize: 18,
           fontWeight: FontWeight.w700,
         ),
         title: _buildTitle(title, showLogo: showLogo),
         actions: showAccountMenu
             ? [...?actions, const BaseAccountMenu()]
             : actions,
       );

  BaseAppBar.section({
    Key? key,
    required String title,
    VoidCallback? onBack,
    bool backEnabled = true,
  }) : this(
         key: key,
         title: title,
         showLogo: false,
         showAccountMenu: false,
         leading: Builder(
           builder: (context) {
             if (onBack == null && backEnabled && !Navigator.canPop(context)) {
               return const SizedBox.shrink();
             }
             return Center(
               child: IconButton.filledTonal(
                 tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                 style: IconButton.styleFrom(
                   backgroundColor: BaseColor.paleLavender,
                   foregroundColor: BaseColor.ink,
                   shape: RoundedRectangleBorder(
                     borderRadius: BorderRadius.circular(BaseSize.radius13),
                   ),
                 ),
                 onPressed: backEnabled
                     ? onBack ?? () => Navigator.maybePop(context)
                     : null,
                 icon: const Icon(
                   Icons.arrow_back_rounded,
                   size: BaseSize.icon19,
                 ),
               ),
             );
           },
         ),
       );

  static Widget _buildTitle(String title, {required bool showLogo}) {
    final label = BaseFitText(title);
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
