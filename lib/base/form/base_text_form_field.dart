import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:flutter/services.dart';

class BaseTextFormField extends StatefulWidget {
  const BaseTextFormField({
    super.key,
    required this.label,
    required this.hintText,
    this.controller,
    this.validator,
    this.onFieldSubmitted,
    this.textInputAction,
    this.keyboardType,
    this.inputFormatters,
    this.autofillHints,
    this.suffixIcon,
    this.prefixIcon,
    this.maxLines = 1,
    this.labelColor,
    this.labelWeight = FontWeight.w700,
    this.labelGap = 4,
    this.inputStyle,
    this.obscureText = false,
    this.isSensitive = false,
  });

  final String label;
  final String hintText;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onFieldSubmitted;
  final TextInputAction? textInputAction;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final int maxLines;
  final Color? labelColor;
  final FontWeight labelWeight;
  final double labelGap;
  final TextStyle? inputStyle;
  final bool obscureText;
  final bool isSensitive;

  @override
  State<BaseTextFormField> createState() => _BaseTextFormFieldState();
}

class _BaseTextFormFieldState extends State<BaseTextFormField> {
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
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            widget.label,
            style: BaseTextStyles.button.copyWith(
              color: widget.labelColor ?? colors.onSurface,
              fontWeight: widget.labelWeight,
            ),
          ),
        ),
        SizedBox(height: widget.labelGap),
        _buildInput(colors),
      ],
    );
  }

  Widget _buildInput(ColorScheme colors) {
    return Semantics(
      label: widget.label,
      child: TextFormField(
        key: _fieldKey,
        focusNode: _focusNode,
        controller: widget.controller,
        validator: _validate,
        onTap: _clearError,
        onChanged: (_) => _clearError(),
        onFieldSubmitted: widget.onFieldSubmitted,
        textInputAction: widget.textInputAction,
        keyboardType: widget.keyboardType,
        inputFormatters: widget.inputFormatters,
        autofillHints: widget.autofillHints,
        obscureText: widget.obscureText,
        maxLines: widget.maxLines,
        autocorrect: !widget.isSensitive,
        enableSuggestions: !widget.isSensitive,
        style: widget.inputStyle ?? BaseTextStyles.body,
        decoration: InputDecoration(
          hintText: widget.hintText,
          prefixIcon: widget.prefixIcon,
          suffixIcon: widget.suffixIcon,
          errorMaxLines: 2,
        ),
      ),
    );
  }
}
