import 'package:hive_flutter/hive_flutter.dart';

part 'login_response.g.dart';

@HiveType(typeId: 1)
class LoginResponse {
  @HiveField(0)
  final String? accessToken;
  @HiveField(1)
  final String? refreshToken;
  @HiveField(2)
  final User? user;
  LoginResponse({this.accessToken, this.refreshToken, this.user});
  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      accessToken: json['accessToken'] ?? "",
      refreshToken: json['refreshToken'] ?? "",
      user: User.fromJson(json['user']),
    );
  }
}

@HiveType(typeId: 2)
class User {
  @HiveField(0)
  final int? id;
  @HiveField(1)
  final String? role;
  @HiveField(2)
  final String? username;
  @HiveField(3)
  final String? fullName;
  User({this.id, this.role, this.username, this.fullName});
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? 0,
      role: json['role'] ?? "",
      username: json['username'] as String?,
      fullName: json['fullName'] as String?,
    );
  }
}
