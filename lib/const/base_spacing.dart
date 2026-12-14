import 'package:flutter/widgets.dart';

abstract final class BaseSpacing {
  static const space2 = 2.0;
  static const space4 = 4.0;
  static const space6 = 6.0;
  static const space8 = 8.0;
  static const space10 = 10.0;
  static const space12 = 12.0;
  static const space13 = 13.0;
  static const space14 = 14.0;
  static const space16 = 16.0;
  static const space18 = 18.0;
  static const space24 = 24.0;

  static const dashboardBody = EdgeInsets.fromLTRB(
    space24,
    space16,
    space24,
    space24,
  );
  static const employeeAccountBody = EdgeInsets.fromLTRB(
    space16,
    space16,
    space16,
    space24,
  );
  static const employeeAccountFooter = EdgeInsets.symmetric(
    horizontal: space16,
    vertical: space8,
  );
  static const _loginHorizontal = 22.0;
  static const loginBody = EdgeInsets.fromLTRB(
    _loginHorizontal,
    11,
    _loginHorizontal,
    20,
  );
  static const loginFooter = EdgeInsets.symmetric(
    horizontal: _loginHorizontal,
    vertical: space12,
  );
  static const loginIllustration = EdgeInsets.symmetric(
    horizontal: 36,
    vertical: 22,
  );
  static const loginHelpIcon = EdgeInsets.only(top: 1);
}
