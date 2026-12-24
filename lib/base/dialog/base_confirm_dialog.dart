import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/dialog/base_surface_dialog.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';

typedef ConfirmDetail = (String label, String value);

/// Asks before an action that changes data. Returns true only on agreement.
Future<bool> showBaseConfirm(
  BuildContext context, {
  required String title,
  required IconData icon,
  String message = ConfirmStrings.check,
  List<ConfirmDetail> details = const [],
  String cancelLabel = ConfirmStrings.cancel,
  String confirmLabel = ConfirmStrings.agree,
  bool danger = false,
  bool positive = false,
  Widget? summary,
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  final accepted = await showDialog<bool>(
    context: context,
    builder: (_) => BaseConfirmDialog(
      title: title,
      icon: icon,
      message: message,
      details: details,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      danger: danger,
      positive: positive,
      summary: summary,
    ),
  );
  return accepted ?? false;
}

class BaseConfirmDialog extends StatelessWidget {
  const BaseConfirmDialog({
    super.key,
    required this.title,
    required this.icon,
    required this.message,
    required this.details,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.danger,
    this.positive = false,
    this.summary,
  });

  final String title, message, cancelLabel, confirmLabel;
  final IconData icon;
  final List<ConfirmDetail> details;
  final bool danger, positive;

  /// Optional block shown between the title and the message.
  final Widget? summary;

  @override
  Widget build(BuildContext context) => BaseSurfaceDialog(
    children: [
      _badge(),
      Text(title, style: BaseTextStyles.screenTitle),
      ?summary,
      Text(
        message,
        style: BaseTextStyles.body.copyWith(color: BaseColor.tetMuted),
      ),
      if (details.isNotEmpty) _detailCard(),
      BaseDialogActions(
        secondary: _button(context, false),
        primary: _button(context, true),
      ),
    ],
  );

  Widget _badge() => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: positive
            ? BaseColor.posMint
            : danger
            ? BaseColor.tetSoftRedBg
            : BaseColor.tetCreamSurface,
      ),
      child: Icon(
        icon,
        size: 24,
        color: positive ? BaseColor.posGreen : BaseColor.tetBurgundy,
      ),
    ),
  );

  Widget _detailCard() => Container(
    padding: const EdgeInsets.all(BaseSpacing.space12),
    decoration: BoxDecoration(
      color: BaseColor.posChip,
      borderRadius: BorderRadius.circular(BaseSize.radius12),
    ),
    child: Column(
      spacing: BaseSpacing.space8,
      children: [for (final detail in details) _detailRow(detail)],
    ),
  );

  Widget _detailRow(ConfirmDetail detail) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: BaseSpacing.space8,
    children: [
      Expanded(flex: 2, child: Text(detail.$1, style: BaseTextStyles.caption)),
      Expanded(
        flex: 3,
        child: Text(
          detail.$2,
          textAlign: TextAlign.end,
          style: BaseTextStyles.itemTitle,
        ),
      ),
    ],
  );

  Widget _button(BuildContext context, bool agree) {
    final appearance = agree
        ? BaseButtonAppearance.stockPrimary
        : BaseButtonAppearance.stockCancel;
    return BaseButton.decorated(
      onPressed: () => Navigator.of(context).pop(agree),
      appearance: appearance,
      height: BaseButtonSize.secondary,
      targetHeight: BaseButtonSize.secondary,
      padding: const EdgeInsets.symmetric(horizontal: BaseSpacing.space8),
      child: BaseFitText(
        agree ? confirmLabel : cancelLabel,
        alignment: Alignment.center,
        style: BaseTextStyles.button.copyWith(
          fontSize: 14,
          color: appearance.foreground(false),
        ),
      ),
    );
  }
}
