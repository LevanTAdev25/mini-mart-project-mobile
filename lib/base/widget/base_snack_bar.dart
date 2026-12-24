import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';

enum BaseSnackBarType { success, error, info }

abstract final class BaseSnackBar {
  static void success(BuildContext context, String message) =>
      show(context, message, type: BaseSnackBarType.success);

  static void error(BuildContext context, String message) =>
      show(context, message, type: BaseSnackBarType.error);

  static void info(BuildContext context, String message) =>
      show(context, message, type: BaseSnackBarType.info);

  static void show(
    BuildContext context,
    String message, {
    BaseSnackBarType type = BaseSnackBarType.info,
  }) => showWith(ScaffoldMessenger.of(context), message, type: type);

  static void showWith(
    ScaffoldMessengerState messenger,
    String message, {
    BaseSnackBarType type = BaseSnackBarType.info,
  }) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(_build(message, type));
  }

  static SnackBar _build(String message, BaseSnackBarType type) {
    final style = _styleFor(type);
    return SnackBar(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: BaseColor.transparent,
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
      duration: const Duration(seconds: 3),
      content: _SnackCard(message: message, style: style),
    );
  }

  static _SnackStyle _styleFor(BaseSnackBarType type) {
    return switch (type) {
      BaseSnackBarType.success => const _SnackStyle(
        background: BaseColor.snackSuccessBg,
        border: BaseColor.snackSuccessBorder,
        iconColor: BaseColor.snackSuccessIcon,
        icon: Icons.check_circle_rounded,
      ),
      BaseSnackBarType.error => const _SnackStyle(
        background: BaseColor.tetSoftRedBg,
        border: BaseColor.snackErrorBorder,
        iconColor: BaseColor.tetRedIcon,
        icon: Icons.error_rounded,
      ),
      BaseSnackBarType.info => const _SnackStyle(
        background: BaseColor.tetCreamSurface,
        border: BaseColor.tetGoldBorder,
        iconColor: BaseColor.tetCrimsonText,
        icon: Icons.info_rounded,
      ),
    };
  }
}

class _SnackStyle {
  const _SnackStyle({
    required this.background,
    required this.border,
    required this.iconColor,
    required this.icon,
  });

  final Color background;
  final Color border;
  final Color iconColor;
  final IconData icon;
}

class _SnackCard extends StatelessWidget {
  const _SnackCard({required this.message, required this.style});

  final String message;
  final _SnackStyle style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: style.border),
        boxShadow: const [
          BoxShadow(
            color: BaseColor.snackShadow,
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(style.icon, size: 22, color: style.iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: BaseColor.tetInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
