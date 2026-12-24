import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_mart_flutter/features/role/controller/role_controller.dart';
import 'package:mini_mart_flutter/features/role/repository/role_repository.dart';

const _role = {'id': 4, 'name': 'STOCK', 'userCount': 0};
RoleRepository _roles(List<RequestOptions> calls) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (o, h) {
        calls.add(o);
        h.resolve(
          Response(
            requestOptions: o,
            statusCode: o.method == 'DELETE' ? 204 : 200,
            data: o.method != 'GET'
                ? null
                : o.path.endsWith('/4')
                ? _role
                : [_role],
          ),
        );
      },
    ),
  );
  return RoleRepository(dio);
}

void main() {
  test('Manager can list and view roles and cannot mutate', () async {
    final calls = <RequestOptions>[];
    final c = RoleController(_roles(calls), admin: false);
    await c.load();
    final detail = await c.detail(c.roles.single);
    expect(detail?.name, 'STOCK');
    expect(await c.save(detail, 'EDITOR', ''), isFalse);
    await c.remove(detail!);
    expect(calls.map((r) => r.path), ['/api/roles', '/api/roles/4']);
  });
  test(
    'Admin sends only changed fields and preserves protected roles',
    () async {
      final calls = <RequestOptions>[];
      final c = RoleController(_roles(calls), admin: true);
      await c.load();
      final role = c.roles.single;
      expect(await c.save(null, 'BAD NAME', ''), isFalse);
      expect(await c.save(null, 'STOCK_CLERK', ''), isTrue);
      expect(await c.save(role, 'STOCK', 'Updated'), isTrue);
      await c.remove(role);
      expect(calls.singleWhere((r) => r.method == 'POST').data, {
        'name': 'STOCK_CLERK',
      });
      expect(calls.singleWhere((r) => r.method == 'PATCH').data, {
        'description': 'Updated',
      });
      expect(
        calls.singleWhere((r) => r.method == 'DELETE').path,
        '/api/roles/4',
      );
      final length = calls.length;
      final admin = (
        id: 1,
        name: 'ADMIN',
        description: '',
        createdAt: role.createdAt,
        userCount: 0,
      );
      await c.remove(admin);
      expect(await c.save(admin, 'EDITOR', ''), isFalse);
      expect(calls.length, length);
    },
  );
}
