import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_font.dart';

/// Typography shared across screens. Select a style by the text's role.
abstract final class BaseTextStyles {
  static const screenTitle = TextStyle(
    fontFamily: BaseFont.family,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: BaseColor.tetInk,
    height: 25 / 18,
  );

  static const sectionTitle = TextStyle(
    fontFamily: BaseFont.family,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: BaseColor.tetInk,
    height: 22 / 16,
  );

  static const itemTitle = TextStyle(
    fontFamily: BaseFont.family,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: BaseColor.tetInk,
    height: 20 / 14,
  );

  static const body = TextStyle(
    fontFamily: BaseFont.family,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: BaseColor.tetInk,
    height: 20 / 14,
  );

  static const button = TextStyle(
    fontFamily: BaseFont.family,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 18 / 13,
  );

  static const tab = TextStyle(
    fontFamily: BaseFont.family,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 18 / 13,
  );

  static TextStyle tabLabel(bool selected) => selected ? button : tab;

  static const caption = TextStyle(
    fontFamily: BaseFont.family,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: BaseColor.tetMuted,
    height: 17 / 12,
  );

  static const metric = TextStyle(
    fontFamily: BaseFont.family,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: BaseColor.tetInk,
    height: 36 / 26,
  );
}
