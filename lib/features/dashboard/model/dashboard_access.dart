enum DashboardDestination {
  overview,
  catalog,
  sales,
  shifts,
  inventoryImport,
  reports,
  accounts,
  invoices,
}

enum DashboardAccess {
  cashier,
  manager,
  admin,
  unknown;

  factory DashboardAccess.fromRole(String? role) => switch (role) {
    'CASHIER' => cashier,
    'MANAGER' => manager,
    'ADMIN' => admin,
    _ => unknown,
  };

  bool get canManageShifts => this == cashier || this == manager;
  bool get canManageProducts => this == admin || this == manager;

  List<DashboardDestination> get shortcuts => switch (this) {
    cashier => const [
      DashboardDestination.sales,
      DashboardDestination.catalog,
      DashboardDestination.shifts,
      DashboardDestination.invoices,
    ],
    manager => const [
      DashboardDestination.sales,
      DashboardDestination.catalog,
      DashboardDestination.inventoryImport,
      DashboardDestination.shifts,
      DashboardDestination.invoices,
    ],
    admin => const [
      DashboardDestination.catalog,
      DashboardDestination.inventoryImport,
      DashboardDestination.reports,
      DashboardDestination.accounts,
      DashboardDestination.invoices,
    ],
    unknown => const [],
  };

  List<DashboardDestination> get tabs => [
    DashboardDestination.overview,
    if (this != unknown) DashboardDestination.catalog,
    if (canManageShifts) ...[
      DashboardDestination.sales,
      DashboardDestination.shifts,
    ],
    if (this == admin) DashboardDestination.reports,
  ];
}
