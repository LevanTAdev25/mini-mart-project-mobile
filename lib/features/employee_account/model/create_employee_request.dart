typedef Employee = ({
  int id,
  String username,
  String name,
  String role,
  bool active,
});
Employee parseEmployee(dynamic item) => (
  id: item['id'] as int,
  username: item['username'] as String,
  name: item['fullName'] as String? ?? '',
  role: item['role'] as String,
  active: item['isActive'] as bool,
);

enum EmployeeRole {
  cashier('CASHIER'),
  manager('MANAGER');

  const EmployeeRole(this.apiValue);

  final String apiValue;
}

class CreateEmployeeRequest {
  const CreateEmployeeRequest({
    required this.username,
    required this.password,
    required this.role,
    this.fullName,
  });

  final String username;
  final String password;
  final EmployeeRole role;
  final String? fullName;

  Map<String, String> toJson() {
    final data = {
      'username': username,
      'password': password,
      'role': role.apiValue,
    };
    if (fullName case final name?) data['fullName'] = name;
    return data;
  }
}
