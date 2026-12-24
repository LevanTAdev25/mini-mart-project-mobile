typedef Role = ({
  int id,
  String name,
  String description,
  int userCount,
  DateTime? createdAt,
});

Role parseRole(Object? data, {Role? summary}) {
  if (data is! Map || data['id'] is! int || data['name'] is! String) {
    throw const FormatException();
  }
  final users = data['userCount'] ?? summary?.userCount;
  if (users is! int ||
      users < 0 ||
      (summary != null && data['id'] != summary.id)) {
    throw const FormatException();
  }
  return (
    id: data['id'] as int,
    name: data['name'] as String,
    description: data['description'] as String? ?? '',
    userCount: users,
    createdAt: DateTime.tryParse(data['createdAt']?.toString() ?? ''),
  );
}

extension RoleAccess on Role {
  bool get system => const {'ADMIN', 'MANAGER', 'CASHIER'}.contains(name);
  bool get removable => !system && userCount == 0;
}
