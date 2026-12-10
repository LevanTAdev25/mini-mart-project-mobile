import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const primary = Color(0xFF5425B9);
  static const ink = Color(0xFF261D38);
  static const muted = Color(0xFF625572);
  static const canvas = Color(0xFFF8F6F4);
  static const outline = Color(0xFFE7DFF0);

  static final light = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: primary).copyWith(
      primary: primary,
      onPrimary: Colors.white,
      onSurface: ink,
      onSurfaceVariant: muted,
      outline: outline,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: const Color(0xFFFDFCFD),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      hintStyle: const TextStyle(fontSize: 13, color: muted),
      suffixIconColor: muted,
      suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      border: _fieldBorder(outline),
      enabledBorder: _fieldBorder(outline),
      focusedBorder: _fieldBorder(primary),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 44),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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
