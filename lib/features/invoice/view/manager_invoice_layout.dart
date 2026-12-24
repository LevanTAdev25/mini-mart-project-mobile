import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

/// Manager V2 header over a body that scrolls on its own.
class ManagerPageLayout extends StatelessWidget {
  const ManagerPageLayout({
    super.key,
    required this.title,
    required this.body,
    this.trailing,
    this.onBack,
  });

  final String title;
  final Widget body;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => BaseWidget(
    safeTop: false,
    safeBottom: false,
    backgroundColor: BaseColor.tetCanvas,
    body: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          StringIcon.managerBgTet,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
        SafeArea(bottom: false, child: _content(context)),
      ],
    ),
  );

  Widget _content(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: BaseSize.contentMaxWidth),
      child: Column(
        children: [
          _header(context),
          Expanded(child: body),
        ],
      ),
    ),
  );

  Widget _header(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Row(
      spacing: 10,
      children: [
        ManagerBackButton(
          onPressed: onBack ?? () => Navigator.maybePop(context),
        ),
        Expanded(child: BaseFitText(title, style: BaseTextStyles.screenTitle)),
        ?trailing,
      ],
    ),
  );
}

/// Scroll padding that keeps the last item above the bottom navigation.
EdgeInsets managerListPadding(BuildContext context) =>
    EdgeInsets.fromLTRB(16, 6, 16, 24 + MediaQuery.paddingOf(context).bottom);
