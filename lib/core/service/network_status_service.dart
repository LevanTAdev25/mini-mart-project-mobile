import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/login/repository/login_repository.dart';

enum NetworkStatus { unknown, offline, unavailable, online }

class NetworkStatusService extends GetxService with WidgetsBindingObserver {
  NetworkStatusService(this.dio, {Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Dio dio;
  final Connectivity _connectivity;
  final status = NetworkStatus.unknown.obs;
  final recovery = ValueNotifier(0);
  final restored = false.obs;
  StreamSubscription<List<ConnectivityResult>>? _changes;
  Timer? _timer;
  Timer? _notice;
  bool _active = true;
  int _revision = 0;
  late final _interceptor = InterceptorsWrapper(onError: _onError);

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    dio.interceptors.add(_interceptor);
    _changes = _connectivity.onConnectivityChanged.listen(
      (_) => _schedule(const Duration(milliseconds: 650)),
      onError: (_) => _schedule(Duration.zero),
    );
    check();
  }

  void _onError(DioException error, ErrorInterceptorHandler handler) {
    if (error.requestOptions.path != StringValue.apiHealth &&
        error.requestOptions.uri.host == Uri.parse(dio.options.baseUrl).host &&
        error.response == null &&
        error.type != DioExceptionType.cancel &&
        status.value == NetworkStatus.online) {
      _schedule(const Duration(milliseconds: 650));
    }
    handler.next(error);
  }

  void _schedule(Duration delay) {
    if (!_active) return;
    _revision++;
    _timer?.cancel();
    _timer = Timer(delay, check);
  }

  Future<void> check() async {
    if (!_active) return;
    _timer?.cancel();
    final revision = ++_revision;
    final next = await _probe();
    if (!_active || revision != _revision) return;
    _publish(next);
    _schedule(Duration(seconds: next == NetworkStatus.online ? 30 : 5));
  }

  Future<NetworkStatus> _probe() async {
    try {
      final links = await _connectivity.checkConnectivity();
      if (links.contains(ConnectivityResult.none)) return NetworkStatus.offline;
    } catch (_) {
      // A missing platform signal still allows an API reachability check.
    }
    try {
      final ok = await LoginRepository(dio).healthy();
      return ok ? NetworkStatus.online : NetworkStatus.unavailable;
    } on DioException catch (error) {
      return error.type == DioExceptionType.connectionError
          ? NetworkStatus.offline
          : NetworkStatus.unavailable;
    } catch (_) {
      return NetworkStatus.unavailable;
    }
  }

  void _publish(NetworkStatus next) {
    final previous = status.value;
    if (previous == next) return;
    status.value = next;
    _notice?.cancel();
    restored.value =
        next == NetworkStatus.online && previous != NetworkStatus.unknown;
    if (!restored.value) return;
    recovery.value++;
    _notice = Timer(const Duration(seconds: 3), () => restored.value = false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    _revision++;
    _timer?.cancel();
    if (_active) check();
  }

  @override
  void onClose() {
    _active = false;
    _timer?.cancel();
    _notice?.cancel();
    _changes?.cancel();
    dio.interceptors.remove(_interceptor);
    WidgetsBinding.instance.removeObserver(this);
    recovery.dispose();
    super.onClose();
  }
}
