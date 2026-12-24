import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/features/employee_account/view/account_dialog.dart';
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';

enum _AccountAction { profile, change, logout, logoutAll }

class BaseAccountMenu extends StatefulWidget {
  const BaseAccountMenu({super.key});

  @override
  State<BaseAccountMenu> createState() => _BaseAccountMenuState();
}

class _BaseAccountMenuState extends BaseAccountState<BaseAccountMenu> {
  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_AccountAction>(
      icon: const Icon(Icons.menu),
      tooltip: StringValue.accountMenu,
      enabled: !_isLoggingOut,
      onSelected: (action) => switch (action) {
        _AccountAction.profile => _showAccount(),
        _AccountAction.change => changePassword(),
        _AccountAction.logout => logout(),
        _AccountAction.logoutAll => logout(all: true),
      },
      color: BaseColor.surface,
      itemBuilder: (_) => [
        _item(
          _AccountAction.profile,
          Icons.person_outline,
          StringValue.accountInfo,
        ),
        _item(
          _AccountAction.change,
          Icons.lock_outline,
          StringValue.changePassword,
        ),
        const PopupMenuDivider(),
        _item(
          _AccountAction.logoutAll,
          Icons.devices_outlined,
          StringValue.accountLogoutAll,
        ),
        _item(
          _AccountAction.logout,
          Icons.logout_rounded,
          StringValue.accountLogout,
        ),
      ],
    );
  }

  PopupMenuItem<_AccountAction> _item(
    _AccountAction action,
    IconData icon,
    String label,
  ) => PopupMenuItem(
    value: action,
    child: Row(
      spacing: BaseSpacing.space12,
      children: [
        Icon(icon, color: BaseColor.primary),
        Expanded(child: Text(label)),
      ],
    ),
  );
  Widget _profile() => FutureBuilder<Map<String, dynamic>>(
    future: Get.find<AuthService>().profile(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Text(StringValue.accountInfoUnavailable);
      }
      if (!snapshot.hasData) return const LinearProgressIndicator();
      final data = snapshot.data!;
      final name = (data['fullName'] as String?)?.trim() ?? '';
      final username = data['username'] as String? ?? '';
      return BaseIdentity(
        title: name.isEmpty ? username : name,
        subtitle: name.isEmpty ? '' : '@$username',
      );
    },
  );

  Future<void> _showAccount() async {
    if (!Get.find<SessionGuard>().allowAction()) return;
    final user = Get.find<AuthService>().getToken()?.user;
    final id = user?.id;
    final role = user?.role?.trim();
    final details = [
      _profile(),
      if (id != null) Text('${StringValue.accountUserId}: $id'),
      if (role != null && role.isNotEmpty)
        BaseBadge(
          '${StringValue.accountRole}: $role',
          icon: Icons.badge_outlined,
        ),
    ];

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BaseColor.surface,
        insetPadding: BaseSpacing.employeeAccountBody,
        title: const Text(StringValue.accountInfo),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: BaseSpacing.space12,
          children: details,
        ),
        actions: [
          BaseButton.action(
            role: BaseButtonRole.text,
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(StringValue.accountClose),
          ),
        ],
      ),
    );
  }
}

abstract class BaseAccountState<T extends StatefulWidget> extends State<T> {
  bool _isLoggingOut = false;
  bool get loggingOut => _isLoggingOut;

  Future<void> changePassword() async {
    if (!Get.find<SessionGuard>().allowAction()) return;
    final changed = await Get.dialog<bool>(
      AccountDialog(change: Get.find<AuthService>().changePassword),
      barrierDismissible: false,
    );
    if (changed != true) return;
    await Get.find<AuthService>().clearSession();
    Get.offAllNamed(AppPages.login, arguments: CashierStrings.passwordChanged);
  }

  Future<void> logout({bool all = false}) async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);
    try {
      final revoked = await Get.find<AuthService>().logout(
        BaseApi().dio,
        all: all,
      );
      if (!revoked && mounted) {
        BaseSnackBar.info(context, StringValue.logoutOffline);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      BaseSnackBar.error(context, StringValue.accountLogoutError);
      return;
    }
    Get.offAllNamed(AppPages.login);
  }
}
