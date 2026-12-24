abstract final class ReportStrings {
  static const title = 'Báo cáo';
  static const business = 'Kinh doanh';
  static const productTab = 'Sản phẩm';
  static const inventoryTab = 'Tồn kho';
  static const day = 'Ngày';
  static const month = 'Tháng';
  static const shift = 'Ca';
  static const lastDays = '7 ngày gần nhất';
  static const lastMonths = '6 tháng gần nhất';
  static const recentShift = 'Ca gần đây';
  static const million = 'Triệu đồng';
  static const thousand = 'Nghìn đồng';
  static const cost = 'Giá vốn';
  static const profit = 'Lợi nhuận gộp';
  static const margin = 'Biên lợi nhuận gộp';
  static const refund = 'Hoàn trả';
  static const inventoryLoss = 'Thất thoát kho';
  static const afterDiscount = 'Sau giảm giá';
  static const beforeDiscount = 'Trước giảm giá';
  static const top = 'Top 3 sản phẩm';
  static const sortedAfter = 'Xếp theo doanh thu sau phân bổ giảm giá';
  static const sortedBefore = 'Xếp theo doanh thu trước giảm giá';
  static const compare = 'Đối chiếu 3 sản phẩm đứng đầu';
  static const discount = 'Giảm giá đã phân bổ';
  static const discountNote = 'Mức giảm giá được phân bổ cho từng sản phẩm.';
  static const noProducts = 'Chưa có sản phẩm bán ra trong ngày này.';
  static const active = 'Đang bán';
  static const inactive = 'Ngừng bán';
  static const all = 'Tất cả';
  static const stockValue = 'Giá trị tồn kho';
  static const activeCaption = 'Hàng đang kinh doanh';
  static const inactiveCaption = 'Hàng đã ngừng kinh doanh';
  static const allCaption = 'Gồm cả hàng đã ngừng kinh doanh';
  static const share = 'Tỷ trọng theo trạng thái bán';
  static const total = 'Tổng giá trị toàn kho';
  static const stockNote =
      'Tính theo giá nhập của các lô còn hiệu lực và chưa hết hạn sử dụng.';
  static const checkStock = 'Kiểm tra kho hàng';
  static const exported = 'Đã lưu báo cáo Excel.';
  static const unavailable = '—';
  static const empty = 'Chưa có giao dịch phù hợp';
  static const suggestion = 'Thử chọn mốc thời gian khác để xem kết quả.';
  static const error = 'Không tải được báo cáo bán hàng.';
  static const stockError = 'Không tải được giá trị tồn kho.';
  static const mixed = 'Chọn khoảng ngày hoặc mã ca, không chọn cả hai.';
  static const invalidDates = 'Chọn đủ hai ngày hoặc chỉ nhập mã ca.';
  static const reversed = 'Từ ngày phải trước hoặc bằng đến ngày.';
  static const invalidShift = 'Mã ca phải là số nguyên dương.';
  static String daysTo(String date) => '7 ngày đến $date';
  static String monthsTo(String month) => '6 tháng đến $month';
  static String monthShort(int month) => 'T$month';
  static String monthTitle(String month) => 'Tháng $month';
  static String shiftTitle(String code, String? date) =>
      date == null ? 'Ca #$code' : 'Ca #$code · $date';
  static String completed(int count) => '$count đơn hoàn tất';
  static String missing(int count) => '$count đơn thiếu giá vốn';
  static String refunded(int? count) =>
      count == null ? refund : '$refund · $count đơn';
  static String money(String amount) => '$amount ₫';
  static String negative(String amount) => '-$amount';
  static String percent(String value) => '$value%';
  static String summary(String range, String label) =>
      '$range · Theo ${label.toLowerCase()}';
}
