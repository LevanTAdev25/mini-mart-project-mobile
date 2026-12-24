enum DashboardDestination {
  overview,
  profile,
  catalog,
  sales,
  shifts,
  inventory,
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

  bool get canManageShifts => this != unknown;
  bool get canSupervise => this == manager || this == admin;
  bool get canSell => this == cashier || this == manager;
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
      DashboardDestination.inventory,
      DashboardDestination.shifts,
      DashboardDestination.invoices,
      DashboardDestination.reports,
    ],
    admin => const [
      DashboardDestination.shifts,
      DashboardDestination.catalog,
      DashboardDestination.inventoryImport,
      DashboardDestination.inventory,
      DashboardDestination.reports,
      DashboardDestination.accounts,
      DashboardDestination.invoices,
    ],
    unknown => const [],
  };

  List<DashboardDestination> get tabs => this == cashier
      ? const [
          DashboardDestination.overview,
          DashboardDestination.sales,
          DashboardDestination.invoices,
          DashboardDestination.profile,
        ]
      : [
          DashboardDestination.overview,
          if (this != unknown) DashboardDestination.catalog,
          if (canSell) DashboardDestination.sales,
          if (canManageShifts) DashboardDestination.shifts,
          if (canSupervise) DashboardDestination.reports,
        ];
}
