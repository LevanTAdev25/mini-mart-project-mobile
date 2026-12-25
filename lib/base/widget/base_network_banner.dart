import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/service/network_status_service.dart';

/// Floating network notice. It overlays the page, so nothing below moves.
class BaseNetworkBanner extends StatelessWidget {
  const BaseNetworkBanner(this.network, {super.key});

  static const motion = Duration(milliseconds: 300);

  final NetworkStatusService network;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.all(BaseSpacing.space8),
        child: Obx(
          () => AnimatedSwitcher(
            duration: motion,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: _slide,
            child: _notice(),
          ),
        ),
      ),
    ),
  );

  Widget _slide(Widget child, Animation<double> animation) => FadeTransition(
    opacity: animation,
    child: SlideTransition(
      position: animation.drive(
        Tween(begin: const Offset(0, -0.6), end: Offset.zero),
      ),
      child: child,
    ),
  );

  Widget _notice() {
    final status = network.status.value;
    final restored = network.restored.value;
    if (status == NetworkStatus.offline) {
      return const _NetworkPill(
        key: ValueKey(NetworkStatus.offline),
        message: StringValue.networkOffline,
        icon: Icons.wifi_off_rounded,
      );
    }
    if (status == NetworkStatus.unavailable) {
      return const _NetworkPill(
        key: ValueKey(NetworkStatus.unavailable),
        message: StringValue.networkUnavailable,
        icon: Icons.cloud_off_rounded,
      );
    }
    if (status != NetworkStatus.online || !restored) {
      return const SizedBox(width: double.infinity);
    }
    return const _NetworkPill(
      key: ValueKey(NetworkStatus.online),
      message: StringValue.networkRestored,
      icon: Icons.check_circle_rounded,
      color: BaseColor.posGreen,
      collapses: false,
    );
  }
}

/// Shows the message, then shrinks to its icon so it stops covering headers.
class _NetworkPill extends StatefulWidget {
  const _NetworkPill({
    super.key,
    required this.message,
    required this.icon,
    this.color = BaseColor.tetBurgundy,
    this.collapses = true,
  });

  final String message;
  final IconData icon;
  final Color color;
  final bool collapses;

  @override
  State<_NetworkPill> createState() => _NetworkPillState();
}

class _NetworkPillState extends State<_NetworkPill> {
  Timer? _timer;
  bool _compact = false;

  @override
  void initState() {
    super.initState();
    if (!widget.collapses) return;
    _timer = Timer(
      const Duration(seconds: 3),
      () => setState(() => _compact = true),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedAlign(
    duration: BaseNetworkBanner.motion,
    curve: Curves.easeInOutCubic,
    alignment: _compact ? Alignment.topRight : Alignment.topCenter,
    heightFactor: 1,
    child: Semantics(
      liveRegion: true,
      label: _compact ? widget.message : null,
      child: Material(
        color: widget.color,
        shape: const StadiumBorder(),
        elevation: 3,
        child: AnimatedSize(
          duration: BaseNetworkBanner.motion,
          curve: Curves.easeInOutCubic,
          child: _content(),
        ),
      ),
    ),
  );

  Widget _content() => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: BaseSpacing.space8,
      vertical: BaseSpacing.space8,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: BaseSpacing.space8,
      children: [
        Icon(widget.icon, color: BaseColor.white, size: BaseSize.icon17),
        if (!_compact) Flexible(child: _label()),
      ],
    ),
  );

  Widget _label() => Text(
    widget.message,
    style: BaseTextStyles.button.copyWith(color: BaseColor.white),
  );
}
