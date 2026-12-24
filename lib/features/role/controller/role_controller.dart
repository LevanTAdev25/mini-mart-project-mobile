import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/role_strings.dart';
import '../model/role.dart';
import '../repository/role_repository.dart';

class RoleController extends BaseGetxController {
  RoleController(this._repository, {required this.admin});
  final RoleRepository _repository;
  final bool admin;
  final roles = <Role>[].obs;
  final error = RxnString();
  static final _name = RegExp(r'^[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)*$');

  @override
  void onInit() {
    super.onInit();
    load();
  }

  String? validate(String? value) =>
      _name.hasMatch(value?.trim() ?? '') ? null : RoleStrings.invalid;

  Future<void> load() => _run(() async {
    final result = await _repository.list();
    if (!isClosed) roles.assignAll(result);
  }, loadingList: true);

  Future<Role?> detail(Role role) async {
    Role? result;
    await _run(() async {
      result = await _repository.detail(role);
    });
    return result;
  }

  Future<bool> save(Role? role, String name, String description) async {
    if (!admin ||
        validate(name) != null ||
        (role?.system == true && name != role?.name)) {
      return false;
    }
    return _write(
      () => _repository.save(role, name.trim(), description.trim()),
    );
  }

  Future<void> remove(Role role) async {
    if (!admin || !role.removable) return;
    await _write(() => _repository.remove(role));
  }

  Future<bool> _write(Future<void> Function() request) async {
    final saved = await _run(request);
    if (saved && !isClosed) await load();
    return saved;
  }

  Future<bool> _run(
    Future<void> Function() request, {
    bool loadingList = false,
  }) async {
    if (isClosed || isShowLoading.value || isLoadingOverlay.value) return false;
    final loading = loadingList ? isShowLoading : isLoadingOverlay;
    loading.value = true;
    error.value = null;
    try {
      await request();
      return true;
    } catch (e) {
      if (!isClosed) {
        error.value = e is BaseErrorResponse
            ? e.serverMessage ?? e.message ?? RoleStrings.error
            : RoleStrings.error;
      }
      return false;
    } finally {
      if (!isClosed) loading.value = false;
    }
  }
}
