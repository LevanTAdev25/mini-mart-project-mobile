import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import '../controller/role_controller.dart';
import '../repository/role_repository.dart';

class RoleBinding extends Bindings {
  @override
  void dependencies() {
    final user = Get.find<AuthService>().getToken()?.user;
    Get.lazyPut(
      () => RoleController(
        RoleRepository(BaseApi().dio),
        admin: user?.role == 'ADMIN',
      ),
    );
  }
}
