import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';

enum _AccountAction { profile, logout }

class BaseAccountMenu extends StatefulWidget {
  const BaseAccountMenu({super.key});

  @override
  State<BaseAccountMenu> createState() => _BaseAccountMenuState();
}

class _BaseAccountMenuState extends State<BaseAccountMenu> {
  bool _isLoggingOut = false;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_AccountAction>(
      icon: const Icon(Icons.menu),
      tooltip: StringValue.accountMenu,
      enabled: !_isLoggingOut,
      onSelected: (action) => switch (action) {
        _AccountAction.profile => _showAccount(),
        _AccountAction.logout => _logout(),
      },
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: _AccountAction.profile,
          child: Text(StringValue.accountInfo),
        ),
        PopupMenuItem(
          value: _AccountAction.logout,
          child: Text(StringValue.accountLogout),
        ),
      ],
    );
  }

  Future<void> _showAccount() async {
    if (!Get.find<SessionGuard>().allowAction()) return;
    final user = Get.find<AuthService>().getToken()?.user;
    final id = user?.id;
    final role = user?.role?.trim();
    final details = [
      if (id != null) Text('${StringValue.accountUserId}: $id'),
      if (role != null && role.isNotEmpty)
        Text('${StringValue.accountRole}: $role'),
    ];

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(StringValue.accountInfo),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: details.isEmpty
              ? const [Text(StringValue.accountInfoUnavailable)]
              : details,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(StringValue.accountClose),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);
    try {
      await Get.find<AuthService>().clearSession();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(StringValue.accountLogoutError)),
      );
      return;
    }
    Get.offAllNamed(AppPages.login);
  }
}
