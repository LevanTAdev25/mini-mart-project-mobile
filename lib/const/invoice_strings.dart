import 'package:mini_mart_flutter/const/sales_strings.dart';
import 'package:mini_mart_flutter/features/invoice/model/invoice.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

abstract final class InvoiceStrings {
  static const statuses = [
    'PENDING_PAYMENT',
    'COMPLETED',
    'REFUNDED',
    'CANCELLED',
  ];
  static const note = 'Lý do hoàn hàng (ít nhất 3 ký tự)';
  static const refundMethod = 'Phương thức hoàn tiền';
  static const refundShift = 'Ca hoàn tiền';
  static const refundedBy = 'Người hoàn tiền';
  static const refundedAt = 'Thời điểm hoàn tiền';
  static const needShift = 'Cần mở ca của bạn để hoàn tiền mặt.';
  static const all = 'Mọi trạng thái';
  static const shiftFilter = 'Mã ca';
  static const invalidShift = 'Nhập mã ca là số nguyên dương.';
  static String status(String value) => switch (value) {
    'PENDING_PAYMENT' => 'Chờ thanh toán',
    'CANCELLED' => 'Đã hủy',
    'COMPLETED' => completed,
    'REFUNDED' => refunded,
    _ => value,
  };
  static const refunded = 'Đã hoàn hàng';
  static const refundTotal = 'Số tiền hoàn';
  static const refund = 'Hoàn toàn bộ đơn';
  static const refundWarning =
      'Hàng sẽ được cộng lại vào các lô ban đầu. Hãy kiểm tra việc hoàn tiền cho khách và đối soát ca trước khi xác nhận.';
  static const cancel = 'Hủy';
  static const checkStatus =
      'Chưa xác nhận được kết quả. Kiểm tra trạng thái hóa đơn trước khi thử lại.';
  static String quantity(InvoiceItem item) =>
      '${item.qty} ${item.unit} × ${ShiftCash.format(item.price)} ${SalesStrings.currency}';
  static const more = 'Tải thêm';
  static const apply = 'Áp dụng';
  static String staff(int id, int shiftId) =>
      '$cashier #$id · $shift #$shiftId';
  static const title = 'Hóa đơn';
  static const orders = 'Lịch sử đơn hàng';
  static const done = 'Hoàn tất';
  static const cancelledOrders = 'Đơn hủy';
  static const cancelled = 'Đã hủy';
  static const returned = 'Đã hoàn';
  static const returns = 'Đã hoàn trả';
  static const today = 'Hôm nay';
  static const yesterday = 'Hôm qua';

  static String orderTime(DateTime instant, DateTime now) {
    final d = vietnam(instant);
    return '${dayLabel(d, now)}, ${_two(d.hour)}:${_two(d.minute)}';
  }

  static String dayLabel(DateTime d, DateTime now) {
    final local = vietnam(now);
    final days = DateTime.utc(
      local.year,
      local.month,
      local.day,
    ).difference(DateTime.utc(d.year, d.month, d.day)).inDays;
    return switch (days) {
      0 => today,
      1 => yesterday,
      _ => date(d),
    };
  }

  static const history = 'Lịch sử hóa đơn';
  static const description = 'Tra cứu đơn đã bán';
  static const detail = 'Hóa đơn bán hàng';
  static const view = 'Xem hóa đơn';
  static const filter = 'Lọc theo ngày';
  static const clear = 'Bỏ lọc';
  static const empty = 'Chưa có hóa đơn trong khoảng thời gian này.';
  static const unavailable =
      'Không tìm thấy hóa đơn hoặc bạn không có quyền xem.';
  static const error = 'Không tải được hóa đơn. Vui lòng thử lại.';
  static const subtotal = 'Tạm tính';
  static const discount = 'Giảm giá';
  static const cashier = 'Thu ngân';
  static const shift = 'Ca';
  static const completed = 'Đã hoàn tất';
  static const save = 'Lưu PDF';
  static const saveError = 'Không lưu được PDF. Vui lòng thử lại.';
  static const saved = 'Đã lưu hóa đơn PDF.';
  static String method(String method) => switch (method) {
    'CASH' => SalesStrings.cash,
    'BANK' => SalesStrings.bank,
    'MIXED' => SalesStrings.split,
    _ => method,
  };
  static String date(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';
  static DateTime vietnam(DateTime instant) =>
      instant.toUtc().add(const Duration(hours: 7));
  static String time(DateTime instant) {
    final d = vietnam(instant);
    return '${date(d)} · ${_two(d.hour)}:${_two(d.minute)}';
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}
