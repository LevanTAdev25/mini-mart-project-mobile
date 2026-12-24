import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_widgets.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

class ManagerCatalogHeader extends StatelessWidget {
  const ManagerCatalogHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.actionLabel,
    this.onAction,
  });

  static const tabsTopInset = 20.0;

  final String title;
  final VoidCallback onBack;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: BaseButtonSize.icon),
      child: Row(
        children: [
          _backButton(context),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: BaseFitText(title, style: BaseTextStyles.screenTitle),
          ),
          if (actionLabel case final label?) ...[
            const SizedBox(width: 8),
            Flexible(
              flex: 2,
              child: Align(
                alignment: Alignment.centerRight,
                child: ManagerCatalogButton(
                  label: label,
                  icon: StringIcon.icPlus,
                  primary: true,
                  onPressed: onAction,
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _backButton(BuildContext context) {
    final label = MaterialLocalizations.of(context).backButtonTooltip;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: ManagerCatalogButton(
        label: label,
        icon: StringIcon.icArrowLeft,
        iconOnly: true,
        onPressed: onBack,
      ),
    );
  }
}

class ManagerCatalogButton extends StatelessWidget {
  const ManagerCatalogButton({
    super.key,
    required this.label,
    this.icon,
    this.iconOnly = false,
    this.primary = false,
    this.outlinedAction = false,
    this.onPressed,
  });

  final String label;
  final String? icon;
  final bool iconOnly;
  final bool primary;
  final bool outlinedAction;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final appearance = primary
        ? BaseButtonAppearance.catalogPrimary
        : outlinedAction
        ? BaseButtonAppearance.catalogAction
        : iconOnly
        ? BaseButtonAppearance.catalogIcon
        : BaseButtonAppearance.catalog;
    return BaseButton.decorated(
      onPressed: onPressed,
      semanticLabel: iconOnly ? label : null,
      height: outlinedAction
          ? BaseButtonSize.secondary
          : BaseButtonSize.compact,
      targetHeight: iconOnly ? BaseButtonSize.icon : BaseButtonSize.secondary,
      width: iconOnly ? 42 : null,
      targetWidth: iconOnly ? BaseButtonSize.icon : 0,
      appearance: appearance,
      padding: EdgeInsets.symmetric(horizontal: iconOnly ? 9 : 12),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: _buildLabel(appearance.foreground(false), primary),
      ),
    );
  }

  Widget _buildLabel(Color color, bool filled) {
    final asset = icon;
    if (iconOnly && asset != null) {
      return Center(
        widthFactor: 1,
        heightFactor: 1,
        child: ManagerSvgIcon(asset, size: 22),
      );
    }
    final style =
        (filled || outlinedAction ? BaseTextStyles.button : BaseTextStyles.tab)
            .copyWith(color: color);
    if (asset == null) {
      return Center(
        heightFactor: 1,
        child: Text(label, style: style, textAlign: TextAlign.center),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        ManagerSvgIcon(asset, size: 18, color: color),
        Flexible(child: BaseFitText(label, style: style)),
      ],
    );
  }
}

class ManagerProductTab extends StatelessWidget {
  const ManagerProductTab({
    super.key,
    required this.label,
    this.selected = false,
    this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => BaseButton.decorated(
    onPressed: onPressed,
    selected: selected,
    height: BaseButtonSize.compact,
    targetHeight: BaseButtonSize.secondary,
    appearance: BaseButtonAppearance.tab,
    padding: const EdgeInsets.symmetric(horizontal: BaseSpacing.space12),
    child: BaseFitText(
      label,
      alignment: Alignment.center,
      style: (selected ? BaseTextStyles.button : BaseTextStyles.tab).copyWith(
        color: BaseButtonAppearance.tab.foreground(selected),
      ),
    ),
  );
}

class ManagerProductScaffold extends StatelessWidget {
  const ManagerProductScaffold({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
    this.onBack,
  });

  final String title;
  final List<Widget> children;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: BaseColor.transparent,
        systemNavigationBarColor: BaseColor.transparent,
        systemNavigationBarDividerColor: BaseColor.transparent,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: BaseWidget(
        safeTop: false,
        safeBottom: false,
        resizeToAvoidBottomInset: true,
        backgroundColor: BaseColor.tetCanvas,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              StringIcon.managerBgTet,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _buildHeader(context),
                  Expanded(child: _buildBody(context)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: BaseSize.contentMaxWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              _BackButton(onTap: onBack ?? () => Navigator.maybePop(context)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BaseTextStyles.screenTitle,
                ),
              ),
              if (trailing case final action?) ...[
                const SizedBox(width: 8),
                action,
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(16, 6, 16, 24 + bottomPad),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: BaseSize.contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: MaterialLocalizations.of(context).backButtonTooltip,
    child: BaseButton.decorated(
      onPressed: onTap,
      height: BaseButtonSize.compact,
      targetHeight: BaseButtonSize.icon,
      width: BaseButtonSize.compact,
      targetWidth: BaseButtonSize.icon,
      appearance: BaseButtonAppearance.back,
      child: const Center(
        child: ManagerSvgIcon(StringIcon.icArrowLeft, size: BaseSize.icon22),
      ),
    ),
  );
}

class ManagerProductCard extends StatelessWidget {
  const ManagerProductCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BaseColor.tetGoldBorder),
      ),
      child: child,
    );
  }
}

class ManagerProductField extends StatefulWidget {
  const ManagerProductField({
    super.key,
    required this.label,
    required this.controller,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.hintText,
    this.suffixIcon,
    this.enabled = true,
  });

  final String label;
  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? hintText;
  final Widget? suffixIcon;
  final bool enabled;

  @override
  State<ManagerProductField> createState() => _ManagerProductFieldState();
}

class _ManagerProductFieldState extends State<ManagerProductField> {
  final _fieldKey = GlobalKey<FormFieldState<String>>();
  final _focusNode = FocusNode();
  bool _clearingError = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChange)
      ..dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (_focusNode.hasFocus) _clearError();
  }

  void _clearError() {
    if (!(_fieldKey.currentState?.hasError ?? false)) return;
    _clearingError = true;
    _fieldKey.currentState?.validate();
    _clearingError = false;
  }

  String? _validate(String? value) {
    if (_clearingError) return null;
    return widget.validator?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: BaseColor.tetMuted,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          key: _fieldKey,
          focusNode: _focusNode,
          controller: widget.controller,
          validator: _validate,
          onTap: _clearError,
          onChanged: (_) => _clearError(),
          keyboardType: widget.keyboardType,
          inputFormatters: widget.inputFormatters,
          enabled: widget.enabled,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: BaseColor.tetInk,
          ),
          decoration: _decoration(),
        ),
      ],
    );
  }

  InputDecoration _decoration() {
    return InputDecoration(
      hintText: widget.hintText,
      hintStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: BaseColor.tetMuted.withValues(alpha: 0.65),
      ),
      filled: true,
      fillColor: BaseColor.white,
      suffixIcon: widget.suffixIcon,
      errorMaxLines: 2,
      errorStyle: const TextStyle(
        fontSize: 12,
        height: 1.3,
        fontWeight: FontWeight.w500,
        color: BaseColor.tetRedIcon,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: _border(BaseColor.tetGoldBorder),
      enabledBorder: _border(BaseColor.tetGoldBorder),
      focusedBorder: _border(BaseColor.tetBurgundy, width: 1.4),
      errorBorder: _border(BaseColor.tetRedIcon, width: 1.3),
      focusedErrorBorder: _border(BaseColor.tetRedIcon, width: 1.5),
    );
  }

  OutlineInputBorder _border(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
}

class ManagerPrimaryButton extends StatelessWidget {
  const ManagerPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onPressed == null ? 0.55 : 1,
    child: BaseButton.decorated(
      onPressed: onPressed,
      height: compact ? BaseButtonSize.compact : BaseButtonSize.primary,
      targetHeight: compact ? BaseButtonSize.secondary : BaseButtonSize.primary,
      padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 20),
      appearance: BaseButtonAppearance.primary,
      child: BaseFitText(
        label,
        alignment: Alignment.center,
        style: BaseTextStyles.button.copyWith(
          color: BaseButtonAppearance.primary.foreground(false),
        ),
      ),
    ),
  );
}

class ManagerSecondaryButton extends StatelessWidget {
  const ManagerSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => BaseButton.decorated(
    onPressed: onPressed,
    height: BaseButtonSize.secondary,
    targetHeight: BaseButtonSize.secondary,
    padding: const EdgeInsets.symmetric(horizontal: BaseSpacing.space16),
    appearance: BaseButtonAppearance.cream,
    child: BaseFitText(
      label,
      alignment: Alignment.center,
      style: BaseTextStyles.button.copyWith(
        color: BaseButtonAppearance.cream.foreground(false),
      ),
    ),
  );
}

class ManagerDangerButton extends StatelessWidget {
  const ManagerDangerButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => BaseButton.decorated(
    onPressed: onPressed,
    height: BaseButtonSize.secondary,
    targetHeight: BaseButtonSize.secondary,
    padding: const EdgeInsets.symmetric(horizontal: BaseSpacing.space16),
    appearance: BaseButtonAppearance.danger,
    child: BaseFitText(
      label,
      alignment: Alignment.center,
      style: BaseTextStyles.button.copyWith(
        color: BaseButtonAppearance.danger.foreground(false),
      ),
    ),
  );
}

class ManagerNoticeBanner extends StatelessWidget {
  const ManagerNoticeBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: BaseColor.tetCreamSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: ManagerSvgIcon(
              StringIcon.icShieldCheck,
              size: 18,
              color: BaseColor.tetCrimsonText,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: BaseColor.tetCrimsonText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
