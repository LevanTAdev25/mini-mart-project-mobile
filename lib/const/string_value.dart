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

  static const dashboardTitle = 'Tổng quan';

  static const apiLoginPath = '/api/auth/login';
  static const apiRefreshPath = '/api/auth/refresh';
  static const apiBadRequest = 'Vui lòng kiểm tra lại dữ liệu đã nhập.';
  static const apiMissingAccessToken = 'Vui lòng đăng nhập để tiếp tục.';
  static const apiUnauthorized = 'Yêu cầu xác thực thất bại.';
  static const apiForbidden = 'Bạn không có quyền thực hiện thao tác này.';
  static const apiNotFound = 'Không tìm thấy dữ liệu được yêu cầu.';
  static const apiConflict = 'Yêu cầu xung đột với dữ liệu hiện tại.';
  static const apiClientError = 'Không thể thực hiện yêu cầu này.';
  static const apiServerError = 'Máy chủ gặp lỗi. Vui lòng thử lại sau.';
}
