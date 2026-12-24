import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_font.dart';

abstract final class ManagerHomeTextStyles {
  static const _fontFamily = BaseFont.family;

  static const avatar = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: BaseColor.white,
  );

  static const greeting = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: BaseColor.tetGreeting,
  );

  static const managerName = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: BaseColor.white,
  );

  static const roleBadge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: BaseColor.white,
  );

  static const revenueLabel = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: BaseColor.tetMuted,
    height: 18 / 13,
  );

  static const revenue = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: BaseColor.tetInk,
    height: 36 / 26,
  );

  static const reportAction = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: BaseColor.tetCrimsonText,
    height: 18 / 13,
  );

  static const metricLabel = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: BaseColor.tetMuted,
    height: 17 / 12,
  );

  static const metricValue = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: BaseColor.tetInkSub,
    height: 22 / 16,
  );

  static const sectionTitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: BaseColor.tetInk,
    height: 22 / 16,
  );

  static const urgentCount = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: BaseColor.tetBurgundy,
    height: 17 / 12,
  );

  static const urgentItemTitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: BaseColor.tetInkSub,
    height: 20 / 14,
  );

  static const pendingShiftTitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: BaseColor.tetInkSub,
    height: 20 / 14,
  );

  static const urgentItemSubtitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: BaseColor.tetMuted,
    height: 17 / 12,
  );

  static const emptyMessage = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: BaseColor.tetMuted,
    height: 18 / 13,
  );

  static const reconcileAction = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    color: BaseColor.tetWarmWhite,
    height: 18 / 12.5,
  );

  static const notificationsTitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: BaseColor.tetInk,
  );

  static const operationLabel = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: BaseColor.tetInkSub,
    height: 17 / 12,
  );

  static const selectedTab = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: BaseColor.tetBurgundy,
  );

  static const unselectedTab = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w500,
    color: BaseColor.tetNavMuted,
  );
}
