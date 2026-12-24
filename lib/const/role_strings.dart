abstract final class RoleStrings {
  static const title = 'Vai trò';
  static const create = 'Tạo vai trò';
  static const edit = 'Sửa vai trò';
  static const name = 'Tên vai trò';
  static const description = 'Mô tả';
  static const created = 'Ngày tạo';
  static const remove = 'Xóa vai trò';
  static const invalid =
      'Dùng chữ in hoa, số và dấu gạch dưới, ví dụ STOCK_CLERK.';
  static const error = 'Không thể xử lý vai trò. Vui lòng thử lại.';
  static const staff = 'Tra cứu tài khoản và vai trò nhân viên.';
  static String count(int users) => '$users tài khoản';
  static String confirm(String name) => 'Xóa vai trò $name?';
}
