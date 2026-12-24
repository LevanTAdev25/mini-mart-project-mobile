/// Text used only by the Manager V2 invoice and report screens.
abstract final class ManagerInvoiceStrings {
  static const filterAction = 'Bộ lọc';
  static const filterTitle = 'Lọc hóa đơn';
  static const fromDate = 'Từ ngày';
  static const toDate = 'Đến ngày';
  static const anyDate = 'Chọn ngày';
  static const workShift = 'Ca làm việc';
  static const state = 'Trạng thái';
  static const allStates = 'Tất cả';
  static const clearFilter = 'Xóa bộ lọc';
  static const applyFilter = 'Áp dụng bộ lọc';
  static const soldItems = 'Sản phẩm đã bán';
  static const originalPayment = 'Thanh toán gốc';
  static const grandTotal = 'Tổng thanh toán';
  static const refundInfo = 'Thông tin hoàn trả';
  static const refundTitle = 'Hoàn trả hóa đơn';
  static const refundReason = 'Lý do hoàn trả bắt buộc';
  static const cashFromShift = 'Tiền mặt được chi từ ca đang mở của bạn.';
  static const noDrawer = 'Không trừ tiền mặt';
  static const openShift = 'Ca đang mở';
  static const drawer = 'Két chi tiền';
  static const performer = 'Người thực hiện';
  static const performedAt = 'Thời gian';
  static const method = 'Phương thức';
  static const invoiceList = 'Danh sách hóa đơn';
  static const toOverview = 'Về tổng quan';
  static const restocked =
      'Hàng trả về lô gốc. Hàng hết hạn không được bán lại.';
  static String bankFirst(String amount) =>
      'Ghi nhận sau khi bạn đã chuyển trả đủ $amount cho khách.';
  static String recordRefund(String amount) => 'Ghi nhận đã hoàn $amount';
  static String refundedOrder(String code) => 'Đã hoàn $code';
  static String cashShift(int? id) =>
      id == null ? 'Ca chi tiền mặt' : 'Ca chi tiền mặt #$id';
  static String openBy(String name) => '$name · Đang mở';
  static String paidOut(String amount) => '-$amount';
  static const exportShort = 'Excel';
  static const netSales = 'Doanh thu thuần';
  static const grossMargin = 'Lãi gộp';
  static const inventoryValue = 'Giá trị tồn theo giá nhập';
  static const viewValuation = 'Xem định giá tồn kho';
  static const exportTitle = 'Xuất báo cáo Excel';
  static const exporting = 'Đang tạo tệp báo cáo…';
  static const exportIdle = 'Chưa lưu tệp. Bạn có thể thử lại.';
  static const exportAction = 'Xuất Excel';
  static const close = 'Đóng';
  static const cancel = 'Hủy';
  static const fileName = 'sales-report.xlsx';

  static String byGroup(String label) => 'Theo ${label.toLowerCase()}';
  static String items(String code, int count) => '$code · $count mặt hàng';
  static String confirmRefund(String amount) => 'Xác nhận hoàn $amount';
  static String dayHeading(String day, String date) =>
      day.isEmpty ? date : '$day, $date';
  static const resultTitle = 'Hóa đơn đã hoàn';
  static String shiftName(int shift) => 'Ca #$shift';
}
