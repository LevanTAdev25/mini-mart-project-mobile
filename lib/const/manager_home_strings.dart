abstract final class ManagerHomeStrings {
  static const greeting = 'Chúc mừng năm mới,';
  static const defaultManagerName = 'Quản lý cửa hàng';
  static const defaultInitials = 'QL';
  static const roleBadge = 'Quản lý';
  static const notificationsTooltip = 'Thông báo';
  static const notificationsTitle = 'Thông báo cần kiểm soát';
  static const notificationsEmpty = 'Hiện chưa có thông báo mới.';
  static const close = 'Đóng';

  static const todayRevenue = 'Doanh thu hôm nay';
  static const viewReport = 'Báo cáo';
  static const completedOrders = 'Đơn hoàn tất';
  static const grossProfit = 'Lợi nhuận gộp';
  static const missingValue = '—';
  static const currency = '₫';

  static const urgentTitle = 'Cần xử lý ngay';
  static const urgentEmpty = 'Không có mục nào cần xử lý ngay.';
  static const reconcileAction = 'Đối soát';
  static const pendingApprovalSuffix = 'Chờ bạn duyệt';

  static const operationsTitle = 'Nghiệp vụ quản lý cửa hàng';
  static const opMyShift = 'Ca của tôi';
  static const opShiftManagement = 'Quản lý ca';
  static const opInvoices = 'Hóa đơn';
  static const opStaff = 'Nhân viên';
  static const opImport = 'Nhập kho';
  static const opStocktake = 'Kiểm kê';
  static const opProducts = 'Sản phẩm';
  static const opMovements = 'Nhật ký kho';

  static const navHome = 'Trang chủ';
  static const navInventory = 'Kho hàng';
  static const navShiftsAndOrders = 'Ca & Đơn';
  static const navReports = 'Báo cáo';
  static const navScanTooltip = 'Bán hàng / Quét mã';

  static const chartTitle = 'Doanh thu';
  static const chartUnitMillion = 'Triệu đồng';
  static const chartUnitThousand = 'Nghìn đồng';
  static const chartSevenDays = '7 ngày';
  static const chartSixMonths = '6 tháng';
  static const chartEmpty = 'Chưa có dữ liệu bán hàng';
  static const chartEmptyHint =
      'Doanh thu sẽ hiển thị khi phát sinh đơn hoàn tất';
  static const chartTodayTag = 'Hôm nay';
  static const chartMonthPrefix = 'Tháng';

  static String ordersCount(int count) => '$count đơn';
  static String urgentCount(int count) => '$count mục';
  static String money(String formatted) => '$formatted $currency';

  static String pendingShiftTitle(int id, int variance, String formattedAbs) {
    final prefix = variance < 0 ? 'thiếu' : 'thừa';
    return 'Ca #$id $prefix $formattedAbs $currency';
  }

  static String pendingShiftSubtitle(String cashier) =>
      '$cashier · $pendingApprovalSuffix';

  static String expiringTitle(int count) => '$count lô sắp hết hạn';
  static String expiringSubtitle(int? days) => days == null
      ? 'Kiểm tra danh sách lô cận hạn'
      : days <= 0
      ? 'Có lô đến hạn hôm nay'
      : 'Lô gần nhất còn $days ngày';

  static String lowStockTitle(int count) => '$count sản phẩm tồn thấp';
  static String lowStockSubtitle(String name, int qty, String unit) =>
      '$name còn $qty $unit'.trim();
}
