import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_font.dart';

abstract final class AppTheme {
  static final light = ThemeData(
    fontFamily: BaseFont.family,
    colorScheme: ColorScheme.fromSeed(seedColor: BaseColor.primary).copyWith(
      primary: BaseColor.primary,
      onPrimary: BaseColor.white,
      onSurface: BaseColor.ink,
      onSurfaceVariant: BaseColor.muted,
      outline: BaseColor.outline,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: BaseColor.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      hintStyle: const TextStyle(fontSize: 13, color: BaseColor.muted),
      suffixIconColor: BaseColor.muted,
      suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      border: _fieldBorder(BaseColor.outline),
      enabledBorder: _fieldBorder(BaseColor.outline),
      focusedBorder: _fieldBorder(BaseColor.primary),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 44),
        textStyle: const TextStyle(
          fontFamily: BaseFont.family,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );

  static OutlineInputBorder _fieldBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );
  }
}
