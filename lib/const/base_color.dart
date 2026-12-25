import 'package:flutter/material.dart';

abstract final class BaseColor {
  static const orderLine = Color(0xFFEFE5D8);
  static const orderIcon = Color(0xFFFEF7E0);
  static const orderGold = Color(0xFFF5D799);
  static const orderMuted = Color(0xFF64748B);
  static const orderInactive = Color(0xFF94A3B8);
  static const orderRed = Color(0xFF881337);
  static const orderGreen = Color(0xFF059669);
  static const returnFill = Color(0xFFFEF2F2);
  static const returnText = Color(0xFFDC2626);
  static const pos = Color(0xFF901338);
  static const posMuted = Color(0xFF526586);
  static const posLine = Color(0xFFF2DFCC);
  static const posChip = Color(0xFFF1F5F9);
  static const posGreen = Color(0xFF008665);
  static const posMint = Color(0xFFECFDF5);
  static const posGradient = LinearGradient(
    colors: [tetHeroStart, tetHeroMid, tetHeroEnd],
    stops: [0.0, 0.55, 1.0],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const splashCream = Color(0xFFFFFBEB);
  static const splashGold = Color(0xFFFDE68A);
  static const splashFill = loginRed;
  static const notice = Color(0xFFFEF3C7);
  static const loginCanvas = Color(0xFFFFF8F0);
  static const loginInk = Color(0xFF0F172A);
  static const loginLabel = Color(0xFF334155);
  static const loginBorder = Color(0xFFCBD5E1);
  static const loginFill = Color(0xFFF8FAFC);
  static const loginRed = Color(0xFF7A1120);
  static const primary = Color(0xFF5425B9);
  static const ink = Color(0xFF261D38);
  static const muted = Color(0xFF625572);
  static const canvas = Color(0xFFF8F6F4);
  static const outline = Color(0xFFE7DFF0);
  static const surface = Color(0xFFFDFCFD);

  static const deepPurple = Color(0xFF2D1949);
  static const lavender = Color(0xFFECE1FC);
  static const paleLavender = Color(0xFFECE5F6);
  static const lavenderAccent = Color(0xFFE6D6FD);
  static const lime = Color(0xFFE5F5C5);
  static const limeAccent = Color(0xFFE4F5BF);
  static const peach = Color(0xFFFFE7D6);
  static const pink = Color(0xFFFFE2EA);

  static const white = Colors.white;
  static const transparent = Colors.transparent;
  static const loadingScrim = Colors.black26;
  static const skeletonBase = Color(0xFFE7EBF0);
  static const skeletonHighlight = Color(0xFFF6F8FA);

  // Luxury Tet Manager V2 palette
  static const tetHeroStart = Color(0xFF8E1410);
  static const tetHeroMid = Color(0xFFC8261A);
  static const tetHeroEnd = Color(0xFFF26B21);
  static const tetButtonStart = tetHeroStart;
  static const tetButtonMid = tetHeroMid;
  static const tetButtonEnd = tetHeroEnd;
  static const tetBurgundy = Color(0xFF881337);
  static const tetCrimsonText = Color(0xFF7A1120);
  static const tetGoldBorder = Color(0xFFEFE2C8);
  static const tetGoldNavBorder = Color(0xFFF0DEC0);
  static const tetGoldTileBorder = Color(0xFFF2C66D);
  static const tetCreamTileSurface = Color(0xFFFFFAEC);
  static const tetGoldFabBorder = Color(0xFFFEF0B8);
  static const tetGoldButtonBorder = Color(0xB8F7DF9E);
  static const tetCreamSurface = Color(0xFFFEF7E0);
  static const tetCanvas = Color(0xFFFAF6EE);
  static const tetGreeting = Color(0xFFFEE2E2);
  static const tetSoftRedBg = Color(0xFFFEF2F2);
  static const tetSoftAmberBg = Color(0xFFFFFBEB);
  static const tetRedIcon = Color(0xFFB91C1C);
  static const tetAmberIcon = Color(0xFFB45309);
  static const tetInk = Color(0xFF0F172A);
  static const tetInkSub = Color(0xFF172542);
  static const tetMuted = Color(0xFF475569);
  static const tetNavMuted = Color(0xFF64748B);
  static const tetDivider = Color(0xFFCBD5E1);
  static const tetCardShadow = Color(0x240F296B);
  static const tetNavShadow = Color(0x1F591F1A);
  static const tetFabShadow = Color(0x4D650A19);
  static const tetGlassOverlay = Color(0x38FFFFFF);
  static const tetGlassBorder = Color(0xBFFFFFFF);
  static const glassShadow = Color(0x330F234B);
  static const glassShade = Color(0x240F234B);
  static const glassHighlight = Color(0x66FFFFFF);
  static const glassClear = Color(0x00FFFFFF);
  static const tetTabSurface = Color(0xEBFFFDF8);
  static const tetTabBorder = Color(0xFFE8DBC5);
  static const tetTabInk = Color(0xFF634E42);
  static const tetTabShadow = Color(0x0D8A662A);
  static const tetWarmWhite = Color(0xFFFFFDF7);
  static const reportTrack = Color(0xFFDFE4EF);
  static const reportSegment = Color(0xFFE4E9F4);
  static const reportBar = Color(0xFF98ADCF);
  static const reportSlate = Color(0xFF7590B8);
  static const reportBlue = Color(0xFF5573A8);
  static const reportTeal = Color(0xFF0F7B6C);
  static const reportAmber = Color(0xFFC77D1A);

  // Manager V2 Revenue Chart palette
  static const chartBorder = Color(0xFFECD6B6);
  static const chartMuted = Color(0xFF526178);
  static const chartSwitchBg = Color(0xFFF7F1EB);
  static const chartSwitchInactiveText = Color(0xFF543F3B);
  static const chartActiveBar = Color(0xFF911429);
  static const chartActiveText = Color(0xFF821123);
  static const chartBar = Color(0xFFE5ACB4);
  static const chartGridLine = Color(0xFFF0EDF0);
  static const chartBaseLine = Color(0xFFDEDDE1);
  static const chartDetailBg = Color(0xFFFFF5F1);
  static const chartDetailLabel = Color(0xFF65464A);

  static const snackSuccessBg = Color(0xFFECFDF5);
  static const snackSuccessBorder = Color(0xFFA7F3D0);
  static const snackSuccessIcon = Color(0xFF15803D);
  static const snackErrorBorder = Color(0xFFFECACA);
  static const snackShadow = Color(0x1F2C1014);
}
