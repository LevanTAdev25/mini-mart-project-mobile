import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';
import 'package:mini_mart_flutter/features/login/model/login_response.dart';

class _Session extends AuthService {
  Duration? lifetime;
  @override
  Duration? remainingLifetime(String token) => lifetime;
  @override
  Future<void> clearSession() async {
    value = LoginResponse();
  }

  LoginResponse value = LoginResponse(
    accessToken: 'old',
    refreshToken: 'first',
    user: User(id: 1, role: 'MANAGER'),
  );
  @override
  LoginResponse getToken() => value;
  @override
  bool isAccessTokenValid(String token) => token == 'old' || token == 'new';
  @override
  Future<void> storeRotation(LoginResponse session) async {
    value = session;
  }
}

_Session _withMock(
  void Function(RequestOptions, RequestInterceptorHandler) onRequest,
) {
  final auth = _Session();
  Get.put<AuthService>(auth);
  Get.put(SessionGuard(auth));
  final dio = BaseApi().dio;
  final mock = InterceptorsWrapper(onRequest: onRequest);
  dio.interceptors.add(mock);
  addTearDown(() {
    dio.interceptors.remove(mock);
    Get.reset();
  });
  return auth;
}

void _reject(RequestOptions o, RequestInterceptorHandler h, int code) {
  h.reject(
    DioException(
      requestOptions: o,
      response: Response(requestOptions: o, statusCode: code),
    ),
    true,
  );
}

void main() {
  test('Password change rotates both tokens and keeps the user', () async {
    final auth = _withMock((options, handler) {
      expect(options.uri.path, StringValue.apiChangePassword);
      handler.resolve(
        Response(
          requestOptions: options,
          statusCode: 200,
          data: {'accessToken': 'new', 'refreshToken': 'second'},
        ),
      );
    });
    final user = auth.value.user;
    await auth.changePassword('current', 'next');
    expect(auth.value.user, same(user));
    expect(auth.accessToken, 'new');
    expect(auth.value.refreshToken, 'second');
  });
  testWidgets(
    'Refresh runs at minute 14, renews its timer and stops at logout',
    (tester) async {
      final calls = <String>[];
      final auth = _withMock((o, h) {
        calls.add(o.path);
        h.resolve(
          Response(
            requestOptions: o,
            statusCode: 200,
            data: {'accessToken': 'new', 'refreshToken': 'second'},
          ),
        );
      })..lifetime = const Duration(minutes: 15);
      final guard = Get.find<SessionGuard>();
      await guard.verifySession();
      await tester.pump(const Duration(minutes: 13, seconds: 59));
      expect(calls, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      expect(calls, [StringValue.apiRefreshPath]);
      expect(auth.value.refreshToken, 'second');
      await tester.pump(const Duration(minutes: 14));
      expect(calls, hasLength(2));
      final logout = auth.logout(BaseApi().dio, all: false);
      await tester.pump(Duration.zero);
      expect(await logout, isTrue);
      await tester.pump(const Duration(minutes: 15));
      expect(calls, [
        StringValue.apiRefreshPath,
        StringValue.apiRefreshPath,
        StringValue.apiLogoutPath,
      ]);
    },
  );
  testWidgets(
    'Pause cancels the timer and resume refreshes a near-expiry token once',
    (tester) async {
      var calls = 0;
      final auth = _withMock((o, h) {
        calls++;
        h.resolve(
          Response(
            requestOptions: o,
            statusCode: 200,
            data: {'accessToken': 'new', 'refreshToken': 'second'},
          ),
        );
      })..lifetime = const Duration(minutes: 15);
      final guard = Get.find<SessionGuard>();
      await guard.verifySession();
      guard.didChangeAppLifecycleState(AppLifecycleState.paused);
      await tester.pump(const Duration(minutes: 14, seconds: 30));
      expect(calls, 0);
      auth.lifetime = const Duration(seconds: 30);
      guard.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pump(Duration.zero);
      expect(calls, 1);
      await tester.pump(const Duration(seconds: 14));
      expect(calls, 1);
      guard.didChangeAppLifecycleState(AppLifecycleState.paused);
    },
  );
  test('Expired replacement cannot overwrite a saved session', () async {
    final auth = _withMock((o, h) {
      h.resolve(
        Response(
          requestOptions: o,
          statusCode: 200,
          data: {'accessToken': 'expired', 'refreshToken': 'second'},
        ),
      );
    });
    await expectLater(auth.refresh(BaseApi().dio), throwsFormatException);
    expect(auth.value.refreshToken, 'first');
  });
  test('Refresh rate limit preserves the session without looping', () async {
    final paths = <String>[];
    final auth = _withMock((o, h) {
      paths.add(o.uri.path);
      _reject(o, h, o.uri.path == StringValue.apiRefreshPath ? 429 : 401);
    });
    await expectLater(
      BaseApi().dio.get(StringValue.apiMe),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          429,
        ),
      ),
    );
    expect(paths, [StringValue.apiMe, StringValue.apiRefreshPath]);
    expect(auth.value.refreshToken, 'first');
    expect(Get.find<SessionGuard>().allowAction(), isTrue);
  });
  test(
    'Concurrent 401 retries keep checkout keys and share one refresh',
    () async {
      var calls = 0;
      final keys = <String>[];
      final auth = _withMock((o, h) {
        if (o.path == StringValue.apiRefreshPath) {
          calls++;
          expect(o.data, {'refreshToken': 'first'});
          return h.resolve(
            Response(
              requestOptions: o,
              statusCode: 200,
              data: {'accessToken': 'new', 'refreshToken': 'second'},
            ),
          );
        }
        if (o.headers['Authorization'] == 'Bearer old') {
          return _reject(o, h, 401);
        }
        expect(o.headers['Authorization'], 'Bearer new');
        keys.add(o.headers[StringValue.idempotencyHeader] as String);
        h.resolve(Response(requestOptions: o, statusCode: 201));
      });
      await Future.wait([
        for (final key in ['a', 'b'])
          BaseApi().dio.post(
            StringValue.apiCheckoutPath,
            options: Options(headers: {StringValue.idempotencyHeader: key}),
          ),
      ]);
      expect(calls, 1);
      expect(keys, unorderedEquals(['a', 'b']));
      expect(auth.value.refreshToken, 'second');
      expect(auth.value.user?.id, 1);
    },
  );
  test(
    'Without a refresh token unauthorized requests are not replayed',
    () async {
      final auth = _Session()..value = LoginResponse(accessToken: 'old');
      Get.put<AuthService>(auth);
      final guard = _RecordingGuard(auth);
      Get.put<SessionGuard>(guard);
      final dio = BaseApi().dio;
      final paths = <String>[];
      final mock = InterceptorsWrapper(
        onRequest: (o, h) {
          paths.add(o.uri.path);
          h.reject(
            DioException(
              requestOptions: o,
              response: Response(requestOptions: o, statusCode: 401),
            ),
            true,
          );
        },
      );
      dio.interceptors.add(mock);
      addTearDown(() {
        dio.interceptors.remove(mock);
        Get.reset();
      });
      await expectLater(
        dio.get(StringValue.apiMe),
        throwsA(isA<DioException>()),
      );
      expect(paths, [StringValue.apiMe]);
      expect(guard.prompts, 1);
      await expectLater(
        dio.post(StringValue.apiChangePassword),
        throwsA(isA<DioException>()),
      );
      expect(guard.prompts, 1);
    },
  );
  test('Health check is public and does not need a local session', () async {
    final dio = BaseApi().dio;
    final mock = InterceptorsWrapper(
      onRequest: (o, h) {
        expect(o.headers.containsKey('Authorization'), isFalse);
        h.resolve(Response(requestOptions: o, statusCode: 200));
      },
    );
    dio.interceptors.add(mock);
    addTearDown(() => dio.interceptors.remove(mock));
    await dio.get(StringValue.apiHealth);
  });
}

class _RecordingGuard extends SessionGuard {
  _RecordingGuard(super.auth);
  int prompts = 0;
  @override
  void requestSignIn(String token) => prompts++;
}
