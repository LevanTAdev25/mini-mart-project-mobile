import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/login/model/login_response.dart';

class AuthService extends GetxService {
  late final Box<LoginResponse> _authBox;
  bool isLoggedIn = false;

  Future<AuthService> init() async {
    _authBox = await Hive.openBox<LoginResponse>(StringValue.sessionBox);
    isLoggedIn = getToken()?.accessToken?.trim().isNotEmpty ?? false;
    return this;
  }

  Future<void> saveSession(LoginResponse session) async {
    await _authBox.put(StringValue.sessionKey, session);
    isLoggedIn = true;
  }

  LoginResponse? getToken() {
    return _authBox.get(StringValue.sessionKey);
  }

  String? get accessToken {
    final token = getToken()?.accessToken?.trim();
    return token == null || token.isEmpty ? null : token;
  }

  bool isAccessTokenValid(String token) {
    final expiresAt = JwtDecoder.tryDecode(token)?['exp'];
    if (expiresAt is! num || !expiresAt.isFinite) return false;
    return expiresAt * Duration.millisecondsPerSecond >
        DateTime.now().millisecondsSinceEpoch;
  }

  Future<void> clearSession() async {
    await _authBox.delete(StringValue.sessionKey);
    isLoggedIn = false;
  }
}
