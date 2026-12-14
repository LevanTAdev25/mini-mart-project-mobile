import 'package:flutter/material.dart';

class BaseTextFormField extends StatelessWidget {
  const BaseTextFormField({
    super.key,
    required this.label,
    required this.hintText,
    this.controller,
    this.validator,
    this.onFieldSubmitted,
    this.textInputAction,
    this.keyboardType,
    this.autofillHints,
    this.suffixIcon,
    this.maxLines = 1,
    this.labelColor,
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
  final Iterable<String>? autofillHints;
  final Widget? suffixIcon;
  final int maxLines;
  final Color? labelColor;
  final TextStyle? inputStyle;
  final bool obscureText;
  final bool isSensitive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: TextStyle(
              color: labelColor ?? colors.onSurface,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4),
        _buildInput(colors),
      ],
    );
  }

  Widget _buildInput(ColorScheme colors) {
    return Semantics(
      label: label,
      child: TextFormField(
        controller: controller,
        validator: validator,
        onFieldSubmitted: onFieldSubmitted,
        textInputAction: textInputAction,
        keyboardType: keyboardType,
        autofillHints: autofillHints,
        obscureText: obscureText,
        maxLines: maxLines,
        autocorrect: !isSensitive,
        enableSuggestions: !isSensitive,
        style: inputStyle ?? TextStyle(fontSize: 13, color: colors.onSurface),
        decoration: InputDecoration(hintText: hintText, suffixIcon: suffixIcon),
      ),
    );
  }
}
