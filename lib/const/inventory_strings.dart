abstract final class StockStrings {
  static const batchCode = 'Mã lô',
      sku = 'Mã sản phẩm',
      initial = 'Số lượng nhập',
      remaining = 'Tồn kho',
      current = 'Tồn kho hiện tại',
      limit = 'Ngưỡng cảnh báo',
      price = 'Giá nhập',
      manufactured = 'Ngày sản xuất',
      before = 'Tồn trước giao dịch',
      change = 'Số lượng thay đổi',
      after = 'Tồn sau giao dịch',
      actor = 'Người thực hiện',
      time = 'Thời gian',
      lowStatus = 'Sắp hết hàng';
  static const heading = 'Theo dõi tồn kho',
      eyebrow = 'KHO HÀNG',
      intro = 'Xem số lượng theo lô, hạn dùng và lịch sử điều chỉnh.',
      noExpiry = 'Không có hạn dùng',
      due = 'Sắp hết hạn',
      available = 'Còn hạn',
      none = 'Hết hàng',
      balanceAfter = 'Tồn sau điều chỉnh',
      reason = 'Lý do điều chỉnh',
      deadline = 'Hạn sử dụng';
  static const title = 'Quản lý kho',
      hint = 'Lô hàng và tồn kho',
      batches = 'Lô hàng',
      low = 'Sắp hết',
      moves = 'Lịch sử';
  static const empty = 'Không có dữ liệu phù hợp.',
      error = 'Không tải được dữ liệu kho.',
      all = 'Tất cả',
      expired = 'Hết hạn',
      soon = 'Hạn trong 30 ngày';
  static const adjust = 'Điều chỉnh kho',
      delta = 'Số lượng thay đổi (+/−)',
      note = 'Ghi chú',
      bad = 'Kiểm tra dấu và số lượng tồn sau điều chỉnh.';
  static const verify =
          'Chưa xác nhận được kết quả. Kiểm tra lịch sử kho trước khi thử lại.',
      done = 'Đã điều chỉnh tồn kho.';
  static const types = {
    'STOCKTAKE_ADJUST': 'Kiểm kê',
    'DAMAGED': 'Hàng hỏng',
    'EXPIRED_WRITEOFF': 'Hủy hết hạn',
    'IMPORT': 'Nhập hàng',
    'RETURN': 'Hoàn hàng',
    'SALE': 'Bán hàng',
  };
  static String balance(int n, String unit) => 'Còn $n $unit';
}
