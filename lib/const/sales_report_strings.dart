abstract final class ReportStrings {
  static const refundedCount = 'Số đơn đã hoàn';
  static const refundedTotal = 'Tiền hoàn trả';
  static const inventoryLoss = 'Thất thoát kho';
  static const netProfit = 'Lợi nhuận ròng ước tính';
  static const grossRevenue = 'Trước giảm giá';
  static const netRevenue = 'Sau giảm giá';
  static const includeInactive = 'Tính cả sản phẩm ngừng bán';
  static const export = 'Xuất Excel',
      exported = 'Đã lưu báo cáo Excel.',
      top = 'Sản phẩm bán chạy',
      valuation = 'Giá trị tồn kho hiện tại',
      quantity = 'Số lượng',
      details = 'Thống kê sản phẩm',
      mixed = 'Chọn khoảng ngày hoặc mã ca, không chọn cả hai.';
  static const current =
      'Tính theo giá nhập. Số liệu có thể cập nhật chậm vài phút.';
  static const topDates = 'Chọn khoảng ngày để xem sản phẩm bán chạy.';
  static const title = 'Doanh thu và lợi nhuận';
  static const description = 'Theo dõi các đơn hàng đã hoàn tất.';
  static const filters = 'Bộ lọc báo cáo';
  static const change = 'Đổi bộ lọc';
  static const apply = 'Áp dụng bộ lọc';
  static const report = 'BÁO CÁO';
  static const filterTitle = 'Lọc kết quả';
  static const filterDescription = 'Chọn khoảng ngày hoặc lọc theo một ca.';
  static const group = 'Nhóm kết quả theo';
  static const day = 'Ngày';
  static const month = 'Tháng';
  static const shift = 'Ca';
  static const from = 'Từ ngày';
  static const to = 'Đến ngày';
  static const pick = 'Chọn ngày';
  static const shiftId = 'Mã ca (tùy chọn)';
  static const hint = 'Nhập mã ca, ví dụ 01';
  static const help = 'Cách lọc';
  static const instructions =
      'Ngày tính theo giờ Việt Nam. Khi lọc theo mã ca, hãy bỏ cả hai mốc ngày.';
  static const invalidDates = 'Chọn đủ hai ngày hoặc chỉ nhập mã ca.';
  static const reversed = 'Từ ngày phải trước hoặc bằng đến ngày.';
  static const invalidShift = 'Mã ca phải là số nguyên dương.';
  static const total = 'DOANH THU TRONG KỲ';
  static const revenue = 'Doanh thu';
  static const cost = 'Giá vốn';
  static const profit = 'Lợi nhuận gộp';
  static const unavailable = '—';
  static const empty = 'Chưa có giao dịch phù hợp';
  static const suggestion = 'Thử đổi khoảng ngày hoặc mã ca để xem kết quả.';
  static const error = 'Không tải được báo cáo bán hàng.';
  static String completed(int count) => '$count đơn hoàn tất';
  static String missing(int count) => '$count đơn thiếu giá vốn';
  static String row(String bucket, int count) => '$bucket · $count đơn';
  static String money(String amount) => '$amount ₫';
  static String results(String label) => 'Kết quả theo ${label.toLowerCase()}';
  static String summary(String range, String label) =>
      '$range · Theo ${label.toLowerCase()}';
}
