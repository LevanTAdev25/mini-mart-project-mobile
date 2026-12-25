import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';

class BaseDialog extends StatelessWidget {
  const BaseDialog._(this._dialog, {super.key});
  final Widget _dialog;

  @override
  Widget build(BuildContext context) => _dialog;

  factory BaseDialog.panel({Key? key, required Widget child}) {
    return BaseDialog._(
      Dialog(
        constraints: const BoxConstraints(maxWidth: 358),
        insetPadding: const EdgeInsets.all(16),
        backgroundColor: BaseColor.white,
        surfaceTintColor: BaseColor.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: BaseColor.tetGoldBorder),
          borderRadius: BorderRadius.circular(BaseSize.radius22),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: child,
        ),
      ),
      key: key,
    );
  }

  factory BaseDialog.loading({
    Key? key,
    required String title,
    required String message,
  }) => BaseDialog.panel(
    key: key,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: BaseSpacing.space12,
      children: [
        const CircleAvatar(
          radius: BaseSize.radius24,
          backgroundColor: BaseColor.tetCreamTileSurface,
          child: SizedBox.square(
            dimension: BaseSize.icon22,
            child: CircularProgressIndicator(
              color: BaseColor.tetBurgundy,
              backgroundColor: BaseColor.tetGoldBorder,
              strokeWidth: 3,
            ),
          ),
        ),
        Text(
          title,
          style: BaseTextStyles.sectionTitle,
          textAlign: TextAlign.center,
        ),
        Text(
          message,
          style: BaseTextStyles.caption.copyWith(color: BaseColor.posMuted),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );

  factory BaseDialog({
    Key? key,
    required String title,
    required String message,
    required IconData icon,
    required String actionLabel,
    required VoidCallback? onAction,
    bool cashier = false,
  }) {
    if (!cashier) {
      return BaseDialog._(
        _standard(title, message, icon, actionLabel, onAction),
        key: key,
      );
    }
    return BaseDialog.panel(
      key: key,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: BaseSpacing.space12,
        children: [
          CircleAvatar(
            backgroundColor: BaseColor.tetCreamTileSurface,
            child: Icon(icon, color: BaseColor.tetBurgundy),
          ),
          Text(
            title,
            style: BaseTextStyles.sectionTitle,
            textAlign: TextAlign.center,
          ),
          Text(
            message,
            style: BaseTextStyles.body,
            textAlign: TextAlign.center,
          ),
          BaseButton.decoratedLabel(label: actionLabel, onPressed: onAction),
        ],
      ),
    );
  }

  static Widget _standard(
    String title,
    String message,
    IconData icon,
    String actionLabel,
    VoidCallback? onAction,
  ) => AlertDialog(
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
      style: BaseTextStyles.body.copyWith(color: BaseColor.muted),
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
