import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import '../model/role.dart';

class RoleRepository {
  const RoleRepository(this._dio);
  final Dio _dio;

  Future<List<Role>> list() async {
    final response = await _dio.get<List<dynamic>>(StringValue.apiRoles);
    return response.data!.map(parseRole).toList();
  }

  Future<Role> detail(Role role) async {
    final response = await _dio.get<Object?>(_path(role));
    return parseRole(response.data, summary: role);
  }

  Future<void> save(Role? role, String name, String description) async {
    if (role == null) {
      await _dio.post<Object?>(
        StringValue.apiRoles,
        data: {
          'name': name,
          if (description.isNotEmpty) 'description': description,
        },
      );
      return;
    }
    final changes = {
      if (!role.system && name != role.name) 'name': name,
      if (description != role.description) 'description': description,
    };
    if (changes.isEmpty) return;
    await _dio.patch<Object?>(_path(role), data: changes);
  }

  Future<void> remove(Role role) async {
    if (!role.removable) throw const FormatException();
    final response = await _dio.delete<void>(_path(role));
    if (response.statusCode != 204) throw const FormatException();
  }

  String _path(Role role) => '${StringValue.apiRoles}/${role.id}';
}
