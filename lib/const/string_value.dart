abstract final class StringValue {
  static const empty = '';

  static const initialRoute = '/';
  static const loginRoute = '/login';
  static const dashboardRoute = '/dashboard';

  static const splashTitle = 'Mini mart';
  static const splashLoginButton = 'sang man login';

  static const loginTitle = "Đăng nhập";
  static const loginStoreHandbook = 'SỔ TAY CỬA HÀNG';
  static const loginWelcome = 'Chào bạn!';
  static const loginDescription = 'Đăng nhập để bắt đầu ngày làm việc.';
  static const loginUsernameLabel = 'Tên đăng nhập';
  static const loginUsernameHint = 'Nhập tên đăng nhập';
  static const loginUsernameRequired = 'Vui lòng nhập tên đăng nhập.';
  static const loginPasswordLabel = 'Mật khẩu';
  static const loginPasswordHint = 'Nhập mật khẩu';
  static const loginPasswordRequired = 'Vui lòng nhập mật khẩu.';
  static const loginShowPassword = 'Hiện mật khẩu';
  static const loginHidePassword = 'Ẩn mật khẩu';
  static const loginAccountHelp = 'Chưa có tài khoản? Hỏi quản trị viên.';
  static const loginButton = 'Đăng nhập';
  static const loginInvalidCredentials =
      'Tên đăng nhập hoặc mật khẩu chưa đúng.';
  static const loginFailure = 'Không thể đăng nhập. Vui lòng thử lại.';
  static const loginConnectionError = 'Không thể kết nối. Vui lòng thử lại.';
  static const sessionBox = 'session';
  static const sessionKey = 'access_token';
  static const loginAnimationAsset = 'assets/animations/ecommerce.json';

  static const accountMenu = 'Menu tài khoản';
  static const accountInfo = 'Thông tin tài khoản';
  static const accountUserId = 'Mã người dùng';
  static const accountRole = 'Vai trò';
  static const accountInfoUnavailable = 'Chưa có thông tin tài khoản.';
  static const accountClose = 'Đóng';
  static const accountLogout = 'Đăng xuất';
  static const accountLogoutError = 'Không thể đăng xuất. Vui lòng thử lại.';

  static const dashboardTitle = 'Tổng quan';
  static const dashboardWorkspace = 'GÓC LÀM VIỆC';
  static const dashboardGreeting = 'Một ngày tốt lành!';
  static const dashboardPrompt = 'Bạn muốn bắt đầu từ đâu hôm nay?';
  static const dashboardShortcuts = 'Lối tắt';
  static const dashboardCatalog = 'Danh mục';
  static const dashboardCatalogDescription = 'Tra cứu sản phẩm';
  static const dashboardSales = 'Bán hàng';
  static const dashboardSalesDescription = 'Tạo đơn mới';
  static const dashboardShifts = 'Ca làm';
  static const dashboardShiftsDescription = 'Mở hoặc đóng ca';
  static const dashboardImport = 'Nhập lô';
  static const dashboardImportDescription = 'Nhập hàng vào kho';
  static const dashboardReports = 'Báo cáo';
  static const dashboardReportsDescription = 'Doanh thu và lợi nhuận';
  static const dashboardAccounts = 'Cấp tài khoản';
  static const dashboardAccountsDescription = 'Tạo tài khoản nhân viên';
  static const dashboardShiftCard = 'Ca bán hàng';
  static const dashboardShiftLoading = 'Đang tải trạng thái ca…';
  static const dashboardShiftClosed = 'CHƯA MỞ CA';
  static const dashboardShiftClosedDescription = 'Mở ca trước khi bán.';
  static const dashboardOpenShift = 'Mở ca';
  static const dashboardShiftOpen = 'ĐANG MỞ CA';
  static const dashboardShiftOpenDescription = 'Ca bán hàng đã sẵn sàng.';
  static const dashboardResumeSales = 'Tiếp tục bán hàng';
  static const dashboardShiftError = 'Không tải được trạng thái ca.';
  static const dashboardRetry = 'Thử lại';
  static const dashboardReportCard = 'Báo cáo bán hàng';
  static const dashboardViewReport = 'Xem báo cáo';
  static const dashboardUnavailable = 'Màn này chưa khả dụng.';

  static const apiLoginPath = '/api/auth/login';
  static const apiRefreshPath = '/api/auth/refresh';
  static const apiCurrentShiftPath = '/api/shifts/current';
  static const apiBadRequest = 'Vui lòng kiểm tra lại dữ liệu đã nhập.';
  static const apiMissingAccessToken = 'Vui lòng đăng nhập để tiếp tục.';
  static const apiUnauthorized = 'Yêu cầu xác thực thất bại.';
  static const apiForbidden = 'Bạn không có quyền thực hiện thao tác này.';
  static const apiNotFound = 'Không tìm thấy dữ liệu được yêu cầu.';
  static const apiConflict = 'Yêu cầu xung đột với dữ liệu hiện tại.';
  static const apiClientError = 'Không thể thực hiện yêu cầu này.';
  static const apiServerError = 'Máy chủ gặp lỗi. Vui lòng thử lại sau.';
}
