import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/core/service/network_status_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';

/// Each mounted page consumes a recovery once, when it becomes visible.
class BaseNetworkRefresh extends StatefulWidget {
  const BaseNetworkRefresh({
    super.key,
    required this.refresh,
    required this.child,
    this.controller,
    this.busy,
  });

  final RefreshCallback refresh;
  final Widget child;
  final BaseGetxController? controller;
  final bool Function()? busy;

  @override
  State<BaseNetworkRefresh> createState() => _BaseNetworkRefreshState();
}

class _BaseNetworkRefreshState extends State<BaseNetworkRefresh> {
  final _network = Get.isRegistered<NetworkStatusService>()
      ? Get.find<NetworkStatusService>()
      : null;
  int _seen = 0;
  bool _visible = false;
  bool _scheduled = false;
  bool _waitForOldRequest = false;

  @override
  void initState() {
    super.initState();
    _seen =
        widget.controller?.lastNetworkRecovery ?? _network?.recovery.value ?? 0;
    _network?.recovery.addListener(_recovered);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible =
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.isCurrentOf(context) != false;
    _schedule();
  }

  void _recovered() {
    _waitForOldRequest = _busy;
    _schedule();
  }

  bool get _busy =>
      widget.controller?.isLoadingOverlay.value == true ||
      (widget.busy?.call() ?? widget.controller?.isShowLoading.value ?? false);

  bool get _pending =>
      mounted &&
      _visible &&
      _network?.status.value == NetworkStatus.online &&
      _seen != _network?.recovery.value &&
      widget.controller?.isClosed != true;

  void _schedule() {
    if (!_pending || _scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _reload() async {
    final revision = _network?.recovery.value;
    try {
      if (!_pending || revision == null) return;
      if (Get.isRegistered<SessionGuard>() &&
          !await Get.find<SessionGuard>().verifySession()) {
        return;
      }
      while (_pending && _waitForOldRequest && _busy) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      if (!_pending || revision != _network?.recovery.value) return;
      _seen = revision;
      widget.controller?.lastNetworkRecovery = revision;
      _waitForOldRequest = false;
      if (!_busy) await widget.refresh();
    } finally {
      _scheduled = false;
      if (mounted && revision != _network?.recovery.value) _schedule();
    }
  }

  @override
  void dispose() {
    _network?.recovery.removeListener(_recovered);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
