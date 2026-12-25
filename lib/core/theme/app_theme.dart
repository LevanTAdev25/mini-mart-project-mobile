import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_font.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';

abstract final class AppTheme {
  static final light = ThemeData(
    fontFamily: BaseFont.family,
    textTheme: const TextTheme(
      headlineLarge: BaseTextStyles.screenTitle,
      headlineMedium: BaseTextStyles.screenTitle,
      headlineSmall: BaseTextStyles.screenTitle,
      titleLarge: BaseTextStyles.screenTitle,
      titleMedium: BaseTextStyles.sectionTitle,
      titleSmall: BaseTextStyles.itemTitle,
      bodyLarge: BaseTextStyles.body,
      bodyMedium: BaseTextStyles.body,
      bodySmall: BaseTextStyles.caption,
      labelLarge: BaseTextStyles.button,
      labelMedium: BaseTextStyles.tab,
      labelSmall: BaseTextStyles.caption,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: BaseColor.tetBurgundy,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: BaseColor.white,
      surfaceTintColor: BaseColor.transparent,
      elevation: 6,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: BaseColor.tetGoldBorder),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      titleTextStyle: BaseTextStyles.itemTitle,
      subtitleTextStyle: BaseTextStyles.caption,
    ),
    dialogTheme: const DialogThemeData(
      titleTextStyle: BaseTextStyles.sectionTitle,
    ),
    focusColor: BaseButtonFeedback.focusOnly.resolve({WidgetState.focused}),
    hoverColor: BaseColor.transparent,
    highlightColor: BaseColor.transparent,
    splashColor: BaseColor.transparent,
    splashFactory: NoSplash.splashFactory,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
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
      hintStyle: BaseTextStyles.caption,
      suffixIconColor: BaseColor.muted,
      suffixIconConstraints: const BoxConstraints(
        minWidth: BaseButtonSize.icon,
        minHeight: BaseButtonSize.icon,
      ),
      border: _fieldBorder(BaseColor.outline),
      enabledBorder: _fieldBorder(BaseColor.outline),
      focusedBorder: _fieldBorder(BaseColor.primary),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style:
          FilledButton.styleFrom(
            backgroundColor: BaseColor.chartActiveBar,
            foregroundColor: BaseColor.white,
            shadowColor: BaseColor.transparent,
            minimumSize: const Size(0, BaseButtonSize.primary),
            textStyle: BaseTextStyles.button,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ).copyWith(
            overlayColor: BaseButtonFeedback.focusOnly,
            elevation: const WidgetStatePropertyAll(0),
          ),
    ),
    chipTheme: const ChipThemeData(
      labelStyle: BaseTextStyles.tab,
      pressElevation: 0,
      shadowColor: BaseColor.transparent,
      selectedShadowColor: BaseColor.transparent,
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(style: _secondaryButton),
    textButtonTheme: TextButtonThemeData(style: _secondaryButton),
    segmentedButtonTheme: SegmentedButtonThemeData(style: _secondaryButton),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(
          Size.square(BaseButtonSize.icon),
        ),
        overlayColor: BaseButtonFeedback.focusOnly,
      ),
    ),
  );

  static final _secondaryButton = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(
      Size(0, BaseButtonSize.secondary),
    ),
    textStyle: const WidgetStatePropertyAll(BaseTextStyles.button),
    overlayColor: BaseButtonFeedback.focusOnly,
  );

  static OutlineInputBorder _fieldBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );
  }
}
