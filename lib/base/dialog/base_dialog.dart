import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';

class BaseDialog extends StatelessWidget {
  const BaseDialog({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String message;
  final IconData icon;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      backgroundColor: BaseColor.surface,
      scrollable: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BaseSize.radius24),
      ),
      icon: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: BaseColor.lavender,
            borderRadius: BorderRadius.circular(BaseSize.radius13),
          ),
          child: Padding(
            padding: const EdgeInsets.all(BaseSpacing.space12),
            child: Icon(icon, color: BaseColor.primary, size: BaseSize.icon22),
          ),
        ),
      ),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(
        message,
        textAlign: TextAlign.center,
        style: text.bodyMedium?.copyWith(color: BaseColor.muted),
      ),
      actions: [
        BaseButton(
          width: double.infinity,
          label: actionLabel,
          onPressed: onAction,
        ),
      ],
    );
  }
}
