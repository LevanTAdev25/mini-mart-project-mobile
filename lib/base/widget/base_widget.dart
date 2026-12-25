import 'package:mini_mart_flutter/base/widget/base_loading.dart';
import 'package:mini_mart_flutter/base/widget/base_network_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/base_color.dart';

abstract class BaseGetWidget<T extends BaseGetxController> extends GetView<T> {
  const BaseGetWidget({super.key});

  Widget buildWidgets();

  RefreshCallback? get networkRefresh => null;

  bool get networkBusy => controller.isShowLoading.value;

  @override
  Widget build(BuildContext context) {
    final refresh = networkRefresh;
    if (refresh == null) return buildWidgets();
    return BaseNetworkRefresh(
      controller: controller,
      refresh: refresh,
      busy: () => networkBusy,
      child: buildWidgets(),
    );
  }

  Widget buildLoadingOverlay(
    Widget Function() child, {
    Color? colorIcon,
    RxString? textLoading,
  }) {
    return Obx(
      () => Stack(
        children: [
          child(),
          if (controller.isLoadingOverlay.value) ...[
            const Positioned.fill(
              child: ModalBarrier(
                color: BaseColor.loadingScrim,
                dismissible: false,
              ),
            ),
            Positioned.fill(
              child: Center(
                child: BaseWidget.buildLoading(
                  colorIcon: colorIcon,
                  textLoading: (textLoading ?? controller.textLoading).value,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget baseShowLoading(Widget Function() child) {
    return Obx(() {
      if (controller.isShowLoading.value) {
        return Center(child: BaseWidget.buildLoading());
      }
      return child();
    });
  }

  Widget buildAppBarBg({
    Widget? child,
    double? height,
    bool borderBottom = false,
  }) {
    return Container(
      width: double.infinity,
      height: height ?? kToolbarHeight,
      decoration: BoxDecoration(
        color: BaseColor.primary,
        borderRadius: borderBottom
            ? const BorderRadius.vertical(bottom: Radius.circular(16))
            : null,
      ),
      child: child,
    );
  }
}

/// A shared page layout with a safe body area and an optional fixed footer.
class BaseWidget extends StatelessWidget {
  const BaseWidget({
    super.key,
    required this.body,
    this.appBar,
    this.backgroundColor,
    this.footer,
    this.safeTop = true,
    this.safeBottom = true,
    this.resizeToAvoidBottomInset,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Color? backgroundColor;

  /// The footer can apply its own bottom inset and background.
  final Widget? footer;
  final bool safeTop;
  final bool safeBottom;
  final bool? resizeToAvoidBottomInset;

  static Widget buildLoading({Color? colorIcon, String? textLoading}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BaseLoading(color: colorIcon),
        if (textLoading != null && textLoading.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(textLoading),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: SafeArea(
        top: safeTop,
        bottom: safeBottom && footer == null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: body),
            // hive_generator's analyzer cannot parse null-aware elements.
            // ignore: use_null_aware_elements
            if (footer case final footerWidget?) footerWidget,
          ],
        ),
      ),
    );
  }
}
