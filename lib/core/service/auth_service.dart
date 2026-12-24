import 'dart:async';

import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/features/login/repository/login_repository.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/login/model/login_response.dart';

class AuthService extends GetxService {
  late final Box<LoginResponse> _authBox;
  bool isLoggedIn = false;

  LoginRepository get _account => LoginRepository(BaseApi().dio);
  Future<Map<String, dynamic>> profile() => _account.profile();

  Future<void> changePassword(String current, String next) async {
    final generation = _generation;
    await _rotation;
    if (_leaving || generation != _generation) throw const FormatException();
    final previous = getToken();
    if (previous == null) throw const FormatException();
    cancelRefresh();
    try {
      final data = await _account.changePassword(current, next);
      if (_leaving || generation != _generation) return;
      if (data is Map && data['accessToken'] is String) {
        await _saveReplacement(data, previous);
      } else {
        await clearSession();
      }
    } catch (_) {
      if (generation == _generation) scheduleRefresh(afterRotation: true);
      rethrow;
    }
  }

  Future<AuthService> init() async {
    _authBox = await Hive.openBox<LoginResponse>(StringValue.sessionBox);
    isLoggedIn = getToken()?.accessToken?.trim().isNotEmpty ?? false;
    return this;
  }

  Future<void> saveSession(LoginResponse session) async {
    _generation++;
    cancelRefresh();
    await _authBox.put(StringValue.sessionKey, session);
    isLoggedIn = true;
    scheduleRefresh();
  }

  LoginResponse? getToken() {
    return _authBox.get(StringValue.sessionKey);
  }

  String? get accessToken {
    final token = getToken()?.accessToken?.trim();
    return token == null || token.isEmpty ? null : token;
  }

  Duration? remainingLifetime(String token) {
    final expiresAt = JwtDecoder.tryDecode(token)?['exp'];
    if (expiresAt is! num || !expiresAt.isFinite) return null;
    return Duration(
      milliseconds:
          (expiresAt * Duration.millisecondsPerSecond).floor() -
          DateTime.now().millisecondsSinceEpoch,
    );
  }

  bool isAccessTokenValid(String token) =>
      (remainingLifetime(token) ?? Duration.zero) > Duration.zero;

  static const _refreshLead = Duration(minutes: 1);
  Timer? _refreshTimer;
  void Function(String token)? onRefreshDue;

  void cancelRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  void scheduleRefresh({bool afterRotation = false}) {
    cancelRefresh();
    final token = accessToken;
    if (token == null || onRefreshDue == null || !canRefresh || _leaving) {
      return;
    }
    final remaining = remainingLifetime(token);
    if (remaining == null || remaining <= Duration.zero) return;
    // Short-lived replacements must not trigger an immediate refresh loop.
    final delay = afterRotation && remaining <= _refreshLead
        ? remaining ~/ 2
        : remaining - _refreshLead;
    _refreshTimer = Timer(delay, () {
      if (!_leaving && token == accessToken) onRefreshDue?.call(token);
    });
  }

  @override
  void onClose() {
    cancelRefresh();
    super.onClose();
  }

  bool get canRefresh => getToken()?.refreshToken?.trim().isNotEmpty == true;
  Future<void>? _rotation;
  bool _leaving = false;
  int _generation = 0;
  int get generation => _generation;

  Future<void> refresh(Dio dio) {
    if (_leaving || !canRefresh) throw const FormatException();
    return _rotation ??= _rotate(
      dio,
      getToken()!,
    ).whenComplete(() => _rotation = null);
  }

  Future<void> _rotate(Dio dio, LoginResponse previous) async {
    final response = await dio.post<Object?>(
      StringValue.apiRefreshPath,
      data: {'refreshToken': previous.refreshToken},
    );
    if (_leaving || !identical(getToken(), previous)) return;
    await _saveReplacement(response.data, previous);
  }

  Future<void> _saveReplacement(Object? data, LoginResponse previous) async {
    if (data case {
      'accessToken': final String access,
      'refreshToken': final String refresh,
    } when isAccessTokenValid(access.trim()) && refresh.trim().isNotEmpty) {
      await storeRotation(
        LoginResponse(
          user: previous.user,
          accessToken: access,
          refreshToken: refresh,
        ),
      );
      scheduleRefresh(afterRotation: true);
      return;
    }
    throw const FormatException();
  }

  Future<void> storeRotation(LoginResponse session) =>
      _authBox.put(StringValue.sessionKey, session);

  Future<bool> logout(Dio dio, {required bool all}) async {
    if (all) {
      await dio.post<void>(StringValue.apiLogoutAllPath);
      await clearSession();
      return true;
    }
    var revoked = true;
    cancelRefresh();
    try {
      await _rotation;
      _leaving = true;
      cancelRefresh();
      if (canRefresh) {
        await dio.post<void>(
          StringValue.apiLogoutPath,
          data: {'refreshToken': getToken()!.refreshToken},
        );
      }
    } catch (_) {
      revoked = false;
    } finally {
      try {
        await clearSession();
      } finally {
        _leaving = false;
      }
    }
    return revoked;
  }

  Future<void> clearSession() async {
    cancelRefresh();
    _generation++;
    await _authBox.delete(StringValue.sessionKey);
    isLoggedIn = false;
  }
}
