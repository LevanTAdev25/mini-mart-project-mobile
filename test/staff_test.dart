import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_mart_flutter/features/employee_account/repository/employee_account_repository.dart';
import 'package:mini_mart_flutter/features/employee_account/controller/employee_account_controller.dart';

void main() {
  test('Filter and lock staff without overwriting the name or role', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    final repo = EmployeeAccountRepository(dio);
    final calls = <RequestOptions>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          calls.add(o);
          h.resolve(
            Response(
              requestOptions: o,
              statusCode: 200,
              data: {
                'rows': [
                  {
                    'username': 'cashier',
                    'role': 'CASHIER',
                    'id': 2,
                    'isActive': true,
                  },
                ],
                'hasMore': false,
              },
            ),
          );
        },
      ),
    );
    final result = await repo.list(1, 'CASHIER', true);
    expect(calls.first.queryParameters['isActive'], true);
    final user = result.rows.single;
    await repo.update(user, user.name, user.role, false);
    expect(calls.last.data, {'isActive': false});
    expect(calls.last.method, 'PATCH');
    expect(EmployeeAccountController.validatePassword('        '), isNotNull);
  });
}
