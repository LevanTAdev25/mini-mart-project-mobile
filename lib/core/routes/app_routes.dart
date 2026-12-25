import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/widget/base_liquid_fill.dart';
import 'package:mini_mart_flutter/features/inventory/inventory_binding.dart';
import 'package:mini_mart_flutter/features/inventory/view/inventory_page.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/features/role/binding/role_binding.dart';
import 'package:mini_mart_flutter/features/role/view/role_page.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/routes/session_middleware.dart';
import 'package:mini_mart_flutter/features/dashboard/binding/dashboard_binding.dart';
import 'package:mini_mart_flutter/features/dashboard/view/dashboard.dart';
import 'package:mini_mart_flutter/features/employee_account/binding/employee_account_binding.dart';
import 'package:mini_mart_flutter/features/employee_account/view/staff_page.dart';
import 'package:mini_mart_flutter/features/login/binding/login_binding.dart';
import 'package:mini_mart_flutter/features/invoice/binding/invoice_binding.dart';
import 'package:mini_mart_flutter/features/invoice/view/invoice_detail_page.dart';
import 'package:mini_mart_flutter/features/invoice/view/invoice_history_page.dart';
import 'package:mini_mart_flutter/features/login/view/login_page.dart';
import 'package:mini_mart_flutter/features/product/binding/product_binding.dart';
import 'package:mini_mart_flutter/features/product/view/catalog_page.dart';
import 'package:mini_mart_flutter/features/product/view/inventory_import_page.dart';
import 'package:mini_mart_flutter/features/sales/binding/sales_binding.dart';
import 'package:mini_mart_flutter/features/sales/view/sales_page.dart';
import 'package:mini_mart_flutter/features/sales_report/binding/sales_report_binding.dart';
import 'package:mini_mart_flutter/features/sales_report/view/sales_report_page.dart';
import 'package:mini_mart_flutter/features/shift/binding/shift_binding.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_history_page.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_page.dart';
import 'package:mini_mart_flutter/features/splash/binding/spash_binding.dart';
import 'package:mini_mart_flutter/features/splash/view/splash_page.dart';

class AppRoutes {
  static final String initial = AppPages.initial;
  static final pages = [
    GetPage(
      name: AppPages.initial,
      page: () => const SplashPage(),
      binding: SplashBinding(),
    ),
    GetPage(
      name: AppPages.login,
      page: () => const LoginPage(),
      binding: LoginBinding(),
      middlewares: [_SplashMiddleware()],
    ),
    GetPage(
      name: AppPages.dashboard,
      page: () => const DashboardPage(),
      binding: DashboardBinding(),
      middlewares: [SessionMiddleware(), _SplashMiddleware()],
    ),
    GetPage(
      name: AppPages.roles,
      page: () => const RolePage(),
      binding: RoleBinding(),
      middlewares: [SupervisorMiddleware()],
    ),
    GetPage(
      name: AppPages.employeeAccount,
      page: () => const StaffPage(),
      binding: EmployeeAccountBinding(),
      middlewares: [EmployeeAccountMiddleware()],
    ),
    GetPage(
      name: AppPages.catalog,
      page: () => const CatalogPage(),
      binding: ProductBinding(),
      middlewares: [SessionMiddleware()],
    ),
    GetPage(
      name: AppPages.invoices,
      page: () => const InvoiceHistoryPage(),
      binding: InvoiceBinding(),
      middlewares: [InvoiceMiddleware()],
    ),
    GetPage(
      name: AppPages.invoiceDetail,
      page: () => const InvoiceDetailPage(),
      binding: InvoiceBinding(detail: true),
      middlewares: [InvoiceMiddleware()],
    ),
    GetPage(
      name: AppPages.salesReport,
      page: () => const SalesReportPage(),
      binding: SalesReportBinding(),
      middlewares: [SupervisorMiddleware()],
    ),
    GetPage(
      name: AppPages.sales,
      page: () => const SalesPage(),
      binding: SalesBinding(),
      middlewares: [SalesMiddleware()],
    ),
    GetPage(
      name: AppPages.inventory,
      page: () => const InventoryPage(),
      binding: InventoryBinding(),
      middlewares: [SupervisorMiddleware()],
    ),
    GetPage(
      name: AppPages.inventoryImport,
      page: () => const InventoryImportPage(),
      binding: ProductBinding(tag: AppPages.inventoryImport),
      middlewares: [SupervisorMiddleware()],
    ),
    GetPage(
      name: AppPages.shifts,
      page: () => const ShiftPage(),
      binding: ShiftBinding(),
      middlewares: [ShiftMiddleware()],
    ),
    GetPage(
      name: AppPages.shiftHistory,
      page: () => const ShiftHistoryPage(),
      binding: ShiftHistoryBinding(),
      middlewares: [ShiftMiddleware(history: true)],
    ),
    GetPage(
      name: AppPages.shiftApproval,
      page: () => const ShiftPage(approvalOnly: true),
      binding: ShiftBinding(approvalOnly: true),
      middlewares: [ShiftMiddleware(approvalOnly: true)],
    ),
  ];
}

class _SplashMiddleware extends GetMiddleware {
  @override
  GetPage? onPageCalled(GetPage? page) {
    if (Get.currentRoute != AppPages.initial) return page;
    return page?.copy(
      customTransition: _SplashReveal(),
      transitionDuration: _SplashReveal.duration,
    );
  }
}

class _SplashReveal extends CustomTransition {
  static const _holdMs = 200;
  static const _drainMs = 1200;
  static const duration = Duration(milliseconds: _holdMs + _drainMs);
  static const _drain = Interval(
    _holdMs / (_holdMs + _drainMs),
    1,
    curve: Cubic(0.28, 0.18, 0.72, 0.82),
  );

  Animation<double>? _routeAnimation;
  late Widget _overlay;

  Widget _wave(Animation<double> animation) {
    if (identical(animation, _routeAnimation)) return _overlay;
    _routeAnimation = animation;
    final level = ReverseAnimation(animation.drive(CurveTween(curve: _drain)));
    return _overlay = ClipPath(
      clipper: BaseLiquidFill(level, draining: true),
      child: const RepaintBoundary(child: SplashPage.background),
    );
  }

  @override
  Widget buildTransition(
    BuildContext context,
    Curve? curve,
    Alignment? alignment,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: child),
        if (!animation.isCompleted) _wave(animation),
      ],
    );
  }
}
