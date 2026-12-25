import 'package:mini_mart_flutter/const/base_font.dart';

abstract final class StringValue {
  static const connectionLostTitle = 'Mất kết nối mạng';
  static const serverNotReadyTitle = 'Máy chủ chưa sẵn sàng';
  static const serverNotReadyMessage =
      'Hệ thống đang khởi động hoặc đang bận. Vui lòng thử lại sau giây lát.';
  static const rateLimitTitle = 'Vui lòng chờ một chút';
  static const networkOffline = 'Không có kết nối Internet';
  static const networkUnavailable = 'Chưa kết nối được với máy chủ Mini Mart';
  static const networkRestored = 'Đã kết nối lại';
  static String forceClosePath(int id) => '/api/shifts/$id/force-close';
  static const apiRoles = '/api/roles';
  static const apiVietQr = '/api/payments/vietqr';
  static const forceClose = 'Đóng ca hộ';
  static const forceReason = 'Lý do đóng ca hộ (3–500 ký tự)';
  static const closedBy = 'Người đóng ca';
  static const approvedBy = 'Người duyệt';
  static const approvedAt = 'Thời điểm duyệt';
  static const approvalNote = 'Ghi chú duyệt ca';
  static const selfApproval = 'Bạn không thể tự duyệt ca của mình.';
  static const pendingPayment =
      'Còn đơn chờ thanh toán. Kiểm tra hóa đơn trước khi đóng ca.';
  static const allEmployees = 'Tất cả nhân viên';
  static const staffLoadFailed = 'Tải lại danh sách nhân viên';
  static const passwordChanged = 'Đã đổi mật khẩu.';
  static const apiHealth = '/health';
  static const checkServer = 'Kiểm tra kết nối',
      serverReady = 'Máy chủ đã sẵn sàng. Hãy đăng nhập lại.';
  static const apiMe = '/api/auth/me';
  static const apiChangePassword = '/api/auth/change-password';
  static const employees = 'Danh sách nhân viên',
      accountEdit = 'Lưu thay đổi',
      active = 'Hoạt động',
      locked = 'Đã khóa',
      all = 'Tất cả',
      emptyUsers = 'Không có tài khoản phù hợp.';
  static const currentPassword = 'Mật khẩu hiện tại',
      newPassword = 'Mật khẩu mới',
      changePassword = 'Đổi mật khẩu',
      resetPassword = 'Đặt lại mật khẩu',
      passwordDone = 'Đã đặt lại mật khẩu.',
      passwordWarning = 'Sau khi đổi mật khẩu, tài khoản cần đăng nhập lại.',
      accountError = 'Không thể cập nhật tài khoản.';
  static const apiLogoutPath = '/api/auth/logout';
  static const apiLogoutAllPath = '/api/auth/logout-all';
  static const accountLogoutAll = 'Đăng xuất mọi thiết bị';
  static const apiRateLimit = 'Quá nhiều yêu cầu. Vui lòng thử lại sau.';
  static const logoutOffline =
      'Đã thoát trên máy này. Chưa thể thu hồi phiên trên máy chủ.';
  static const empty = '';

  static const initialRoute = '/';
  static const loginRoute = '/login';
  static const dashboardRoute = '/dashboard';
  static const employeeAccountRoute = '/employee-account';
  static const shiftsRoute = '/shifts';
  static const shiftHistoryRoute = '/shift-history';
  static const shiftApprovalRoute = '/shift-approval';
  static const catalogRoute = '/catalog';
  static const salesRoute = '/sales';
  static const invoicesRoute = '/invoices';
  static const invoiceDetailRoute = '/invoice-detail';
  static const salesReportRoute = '/sales-report';
  static const inventoryImportRoute = '/inventory-import';

  static const splashTitle = 'Mini mart';
  static const authFont = BaseFont.family;
  static const buttonFont = 'Inter';
  static const splashBrand = 'MINI MART';
  static const splashSlogan = 'Bán hàng nhanh · Quản lý kho thông minh';
  static const splashChecking = 'Đang kiểm tra phiên đăng nhập...';
  static const splashVersion = 'Phiên bản 2.0 · Mobile POS';
  static const loginBrand = 'Mini Mart Pro';
  static const loginSubtitle = 'Quản lý bán hàng';
  static const splashLoginButton = 'sang man login';

  static const loginWelcome = 'Đăng nhập tài khoản';
  static const loginDescription = 'Đăng nhập để bắt đầu ngày làm việc.';
  static const loginUsernameLabel = 'Tên đăng nhập';
  static const loginUsernameHint = 'Nhập tên đăng nhập';
  static const loginUsernameRequired = 'Vui lòng nhập tên đăng nhập.';
  static const loginPasswordLabel = 'Mật khẩu';
  static const loginPasswordHint = 'Nhập mật khẩu';
  static const loginPasswordRequired = 'Vui lòng nhập mật khẩu.';
  static const loginShowPassword = 'Hiện mật khẩu';
  static const loginHidePassword = 'Ẩn mật khẩu';
  static const loginAccountHelp =
      'Tài khoản do Quản trị viên cấp. Liên hệ quản lý nếu cần đặt lại mật khẩu.';
  static const loginButton = 'Đăng nhập';
  static const loginInvalidCredentials =
      'Tên đăng nhập hoặc mật khẩu chưa đúng.';
  static const loginFailure = 'Không thể đăng nhập. Vui lòng thử lại.';
  static const loginConnectionError = 'Không thể kết nối. Vui lòng thử lại.';
  static const sessionBox = 'session';
  static const sessionKey = 'access_token';
  static const sessionExpiredTitle = 'Phiên đăng nhập hết hạn';
  static const sessionExpiredMessage = 'Vui lòng đăng nhập lại để tiếp tục.';
  static const sessionSignInAgain = 'Đăng nhập lại';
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
  static const dashboardAccounts = 'Nhân viên';
  static const staffHeading = 'NHÂN SỰ',
      staffHint = 'Quản lý vai trò và quyền truy cập của nhân viên.',
      staffStatus = 'Trạng thái',
      adminRole = 'Quản trị viên',
      editStaff = 'Sửa thông tin';
  static const dashboardAccountsDescription = 'Tài khoản và phân quyền';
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

  static const shiftOpeningTitle = 'Mở ca bán hàng';
  static const shiftOpeningEyebrow = 'BẮT ĐẦU CA LÀM';
  static const shiftReadyTitle = 'Sẵn sàng bán hàng?';
  static const shiftOpeningDescription =
      'Đếm tiền mặt trong ngăn kéo trước khi mở ca.';
  static const shiftOpeningCash = 'Tiền mặt đầu ca';
  static const shiftQuickAmounts = 'Chọn nhanh';
  static const shiftOpeningHint = '0';
  static const shiftOpeningInfo =
      'Tiền đầu ca dùng để đối chiếu với tiền mặt thực tế khi đóng ca.';
  static const shiftActiveTitle = 'Bạn có ca đang mở';
  static const shiftActiveEyebrow = 'CA BÁN HÀNG';
  static const shiftActiveDescription =
      'Tiếp tục ca này để ghi nhận đơn hàng mới.';
  static const shiftStartedAt = 'Bắt đầu lúc';
  static const shiftClosingTitle = 'Đóng ca';
  static const shiftClosingSubtitle = 'Chốt tiền cuối ca';
  static const shiftClosingEyebrow = 'KIỂM KÊ';
  static const shiftClosingDescription = 'Đếm toàn bộ tiền mặt trong ngăn kéo.';
  static const shiftClosingShortcut = 'Kiểm đếm tiền mặt cuối ca';
  static const shiftActiveStatus = 'Đang mở';
  static const shiftActualCash = 'Tiền mặt thực đếm';
  static const shiftActualCashHint = 'Ví dụ: 120.000';
  static const shiftNote = 'Giải trình chênh lệch';
  static const shiftNoteHint = 'Ví dụ: Quên ghi nhận tiền lẻ…';
  static const shiftClosingInfo =
      'Nếu có chênh lệch, cần gửi giải trình để quản lý duyệt ca.';
  static const shiftConfirmClose = 'Xác nhận đóng ca';
  static const shiftResultTitle = 'Kết quả đóng ca';
  static const shiftBalanced = 'Ca đã cân tiền!';
  static const shiftBalancedDescription =
      'Tiền mặt thực đếm khớp với hệ thống.';
  static const shiftClosed = 'ĐÓNG XONG';
  static const shiftAwaitingApproval = 'Ca đang chờ duyệt';
  static const shiftAwaitingDescription =
      'Đã gửi số tiền kiểm đếm và giải trình chênh lệch.';
  static const shiftCashVariance = 'CHÊNH LỆCH TIỀN MẶT';
  static const shiftCashShort = 'Tiền thực đếm thấp hơn tiền dự kiến.';
  static const shiftCashOver = 'Tiền thực đếm cao hơn tiền dự kiến.';
  static const shiftReconcile = 'Đối soát tiền mặt';
  static const shiftExpectedCash = 'Tiền mặt dự kiến';
  static const shiftVariance = 'Chênh lệch';
  static const shiftCashOnly =
      'Chỉ các khoản thanh toán tiền mặt được tính vào tiền ca.';
  static const shiftNoteSent = 'Giải trình đã gửi';
  static const shiftBackToDashboard = 'Về tổng quan';
  static const shiftCode = 'Ca';
  static const shiftCurrency = '₫';
  static const shiftPendingTitle = 'Ca chờ duyệt';
  static const shiftPendingDescription =
      'Xem giải trình của thu ngân trước khi duyệt ca.';
  static const shiftApprovalShortcut = 'Xem giải trình và duyệt ca lệch tiền';
  static const shiftPendingCount = 'ca đang chờ';
  static const shiftPendingEmpty = 'Danh sách đã trống';
  static const shiftPendingEmptyDescription =
      'Ca có chênh lệch tiền sẽ xuất hiện tại đây.';
  static const shiftApprovalTitle = 'Duyệt ca';
  static const shiftReview = 'Kiểm tra ca';
  static const shiftApprovalNote = 'Giải trình của thu ngân';
  static const shiftOpenedAt = 'Mở ca lúc';
  static const shiftClosedAt = 'Đóng ca lúc';
  static const shiftApprovalConfirm = 'Xác nhận duyệt';
  static const shiftApprove = 'Duyệt và đóng ca';
  static const shiftApprovePrompt =
      'Ca sẽ chuyển sang trạng thái Đã đóng sau khi duyệt.';
  static const shiftApprovalResult = 'Kết quả duyệt ca';
  static const shiftApproved = 'Đã duyệt ca';
  static const shiftApprovedDescription =
      'Ca đã chuyển sang trạng thái Đã đóng.';
  static const shiftApprovedStatus = 'ĐÃ ĐÓNG';
  static const shiftPendingStatus = 'CHỜ DUYỆT';
  static const shiftPendingChanged = 'Ca không còn chờ duyệt';
  static const shiftPendingChangedDescription =
      'Trạng thái ca đã thay đổi từ khi bạn mở chi tiết.';
  static const shiftReloadPendingTitle = 'Cần tải lại danh sách';
  static const shiftReloadPendingDescription =
      'Tải lại để xem những ca hiện còn chờ duyệt.';
  static const shiftReloadPending = 'Tải lại danh sách';
  static const shiftSeePending = 'Xem danh sách ca';
  static const shiftIdLabel = 'Mã ca';
  static const shiftShortLabel = 'Thiếu';
  static const shiftOverLabel = 'Thừa';
  static const shiftUnknownCashier = 'Không có thông tin thu ngân';
  static const shiftHistoryTitle = 'Lịch sử ca của tôi';
  static const shiftHistoryDescription =
      'Xem trạng thái và đối soát các ca của bạn.';
  static const shiftHistoryAll = 'Tất cả';
  static const shiftHistoryClosed = 'Đã đóng';
  static const shiftHistoryPending = 'Chờ duyệt';
  static const shiftHistoryEmpty = 'Chưa có ca phù hợp.';
  static const shiftHistoryLoadMore = 'Tải thêm';
  static const shiftHistoryError =
      'Không tải được lịch sử ca. Vui lòng thử lại.';
  static const shiftHistoryAccountMissing =
      'Không xác định được tài khoản. Vui lòng đăng nhập lại để xem lịch sử ca.';
  static const shiftInvalidCash =
      'Nhập số tiền từ 0 đến 9.999.999.999.999,99 ₫.';
  static const shiftNoteRequired = 'Vui lòng giải trình khoản tiền chênh lệch.';
  static const shiftOpenError = 'Không thể mở ca. Vui lòng thử lại.';
  static const shiftCloseError = 'Không thể đóng ca. Vui lòng thử lại.';
  static const shiftPendingError = 'Không tải được danh sách ca chờ duyệt.';
  static const shiftApproveError = 'Không thể duyệt ca. Vui lòng thử lại.';

  static const employeeAccountEyebrow = 'QUẢN TRỊ VIÊN';
  static const employeeAccountTitle = 'Thêm nhân viên';
  static const employeeAccountDescription =
      'Tạo thông tin đăng nhập và chọn quyền phù hợp.';
  static const employeeNameLabel = 'Tên đầy đủ (tùy chọn)';
  static const employeeNameHint = 'Nguyễn Văn An';
  static const employeeNameTooLong = 'Tên đầy đủ tối đa 100 ký tự.';
  static const employeeUsernameHint = 'thu_ngan_01';
  static const employeeUsernameTooLong = 'Tên đăng nhập tối đa 50 ký tự.';
  static const employeeUsernameTaken = 'Tên đăng nhập đã tồn tại.';
  static const employeePasswordHint = 'Nhập ít nhất 8 ký tự';
  static const employeePasswordTooShort = 'Mật khẩu phải có ít nhất 8 ký tự.';
  static const employeePasswordTooLong = 'Mật khẩu tối đa 72 byte UTF-8.';
  static const employeeCashier = 'Thu ngân';
  static const employeeCashierDescription = 'Bán hàng, mở và đóng ca';
  static const employeeManager = 'Quản lý';
  static const employeeManagerDescription =
      'Bán hàng, quản lý sản phẩm và nhập kho';
  static const employeeAccountSubmit = 'Tạo tài khoản';
  static const employeeAccountSuccess = 'Đã tạo tài khoản nhân viên.';
  static const employeeAccountFailure =
      'Không thể tạo tài khoản. Vui lòng thử lại.';

  static const apiLoginPath = '/api/auth/login';
  static const apiRefreshPath = '/api/auth/refresh';
  static const apiCurrentShiftPath = '/api/shifts/current';
  static const apiShiftHistoryPath = '/api/shifts/history';
  static const apiOpenShiftPath = '/api/shifts/open';
  static const apiCloseShiftPath = '/api/shifts/close';
  static const apiPendingShiftsPath = '/api/shifts/pending';
  static const apiApproveShiftPath = '/api/shifts/approve';
  static const apiCreateUserPath = '/api/users';
  static const apiProductsPath = '/api/products';
  static const apiVietQrPath = '/api/payments/vietqr';
  static const vietQrHost = 'img.vietqr.io';
  static const apiCheckoutPath = '/api/pos/checkout';
  static const apiOrdersPath = '/api/orders';
  static const apiSalesReportPath = '/api/reports/sales';
  static const idempotencyHeader = 'Idempotency-Key';
  static const pendingSalesBox = 'pending_sales';
  static const apiProductBarcodePath = '$apiProductsPath/barcode';
  static const apiProductUnitsSegment = 'units';
  static const apiInventoryImportPath = '/api/inventory/import';
  static const apiBadRequest = 'Vui lòng kiểm tra lại dữ liệu đã nhập.';
  static const apiMissingAccessToken = 'Vui lòng đăng nhập để tiếp tục.';
  static const apiUnauthorized = 'Yêu cầu xác thực thất bại.';
  static const apiForbidden = 'Bạn không có quyền thực hiện thao tác này.';
  static const apiNotFound = 'Không tìm thấy dữ liệu được yêu cầu.';
  static const apiConflict = 'Yêu cầu xung đột với dữ liệu hiện tại.';
  static const apiClientError = 'Không thể thực hiện yêu cầu này.';
  static const apiServerError = 'Máy chủ gặp lỗi. Vui lòng thử lại sau.';
}
