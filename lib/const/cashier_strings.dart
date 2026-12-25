import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/const/string_value.dart';

abstract final class CashierStrings {
  static const drawer = 'Tiền mặt dự kiến trong két';
  static const sellNow = 'Bán hàng ngay';
  static String ordersCount(int count) => '$count đơn';
  static String shiftsCount(int count) => '$count ca';
  static String loaded(String count) => 'Đã tải $count';

  static String orderInfo(Invoice order) =>
      '${_orderClock(order)} · ${InvoiceStrings.shift} #${order.shiftId}';
  static const unavailable = 'Chưa có số liệu';
  static String activeShift(int id) => 'Ca #$id đang mở';
  static String opening(String money) => 'Đầu ca: $money';
  static String cashChange(String money) => 'Thu tiền mặt: $money';
  static String money(int amount, {bool signed = false}) {
    final prefix = signed && amount > 0 ? '+' : '';
    return '$prefix${ShiftCash.format(amount)} ${StringValue.shiftCurrency}';
  }

  static const recentOrders = 'Đơn gần đây trong ca';
  static const viewAll = 'Xem tất cả';
  static const noOrders = 'Chưa có đơn hàng';
  static const noOrdersHint = 'Đơn hàng trong ca sẽ hiển thị tại đây.';
  static const noMatchingOrders = 'Chưa có đơn hàng phù hợp';
  static const noMatchingOrdersHint =
      'Thử thay đổi bộ lọc để xem đơn hàng khác.';
  static const noMatchingShifts = 'Chưa có ca làm việc phù hợp';
  static const noMatchingShiftsHint = 'Thử thay đổi bộ lọc để xem các ca khác.';
  static const mixedPayment = 'Tiền mặt + CK';

  static String _orderClock(Invoice order) {
    final date = InvoiceStrings.vietnam(order.createdAt);
    return "${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
  }

  static String recentOrderInfo(Invoice order) {
    final time = _orderClock(order);
    final methods = order.payments.map((p) => p.method).toSet();
    if (methods.isEmpty) return time;
    final mixed =
        methods.contains('MIXED') || methods.containsAll({'CASH', 'BANK'});
    final label = mixed
        ? mixedPayment
        : methods.map(InvoiceStrings.method).join(' + ');
    return '$time · $label';
  }

  static const reconcile = '& Đối soát két';
  static const revenue = 'Doanh thu tiền mặt';
  static const submitNote = 'Gửi giải trình & Đóng ca';
  static const open = 'Mở ca bán hàng mới';
  static const confirm = 'Xác nhận mở ca';
  static const openingHint = 'Nhập số tiền mặt thực tế có trong két đầu ca';
  static const openingLabel = 'Tiền mặt đầu ca (VNĐ) *';
  static const openingNotice =
      'Mỗi tài khoản chỉ mở tối đa 1 ca tại một thời điểm.';
  static const actual = 'Tiền thực đếm trong két *';
  static const closingHint = 'Nhập số tiền thực tế cuối ca';
  static const closingRequired = 'Vui lòng nhập số tiền cuối ca.';
  static const openingRequired = 'Vui lòng nhập số tiền đầu ca.';
  static const invalidAmount = 'Số tiền không hợp lệ.';
  static const amountLimit = 'Số tiền vượt quá giới hạn cho phép.';
  static const closedSuccessfully = 'Đóng ca thành công!';
  static const variance = 'Chênh lệch';
  static const note = 'Lý do giải trình (bắt buộc khi lệch tiền) *';
  static const recount = 'Kiểm đếm lại';
  static const profile = 'Tài khoản cá nhân';
  static const info = 'Thông tin tài khoản của bạn';
  static const role = 'THU NGÂN';
  static const active = 'THU NGÂN · ĐANG HOẠT ĐỘNG';
  static const currentShift = 'Ca hiện tại';
  static const myOrders = 'Chỉ hiển thị hóa đơn do bạn lập';
  static const soldItems = 'Sản phẩm đã bán';
  static const returnHelp =
      'Cần hoàn trả đơn? Liên hệ Quản lý hoặc Giám đốc xử lý.';
  static const history = 'Lịch sử ca làm việc';
  static const historyHint = 'Xem các ca đã mở và đối soát';
  static const invoices = 'Hóa đơn đã lập';
  static const invoicesHint = 'Tra cứu đơn trong ca của bạn';
  static const passwordHint = 'Thu hồi mọi phiên đăng nhập cũ';
  static const passwordTitle = 'Đổi mật khẩu tài khoản';
  static const passwordRules =
      'Mật khẩu mới cần ít nhất 8 ký tự, tối đa 72 byte UTF-8 và không chỉ gồm khoảng trắng.';
  static const passwordWarning =
      'Sau khi đổi mật khẩu, tất cả thiết bị sẽ bị đăng xuất để bảo mật.';
  static const updatePassword = 'Cập nhật mật khẩu';
  static const passwordChanged =
      'Đổi mật khẩu thành công. Vui lòng đăng nhập lại bằng mật khẩu mới.';
  static const logout = 'Đăng xuất thiết bị này';
  static const logoutHint = 'Đăng xuất khỏi thiết bị đang dùng';
  static const logoutAll = 'Đăng xuất tất cả thiết bị';
  static const logoutAllHint = 'Bảo mật phiên làm việc';
}
