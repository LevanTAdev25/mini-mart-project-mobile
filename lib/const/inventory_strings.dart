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
  static const warehouseTitle = 'Kho hàng',
      lowStockTitle = 'Tồn kho thấp',
      movementsTitle = 'Nhật ký kho',
      batchDetailTitle = 'Chi tiết lô hàng',
      stocktakeTitle = 'Kiểm kê theo lô',
      damagedTitle = 'Báo hỏng',
      importBatchShort = 'Nhập lô',
      tabBatches = 'Lô hàng',
      tabProducts = 'Sản phẩm',
      tabMovements = 'Nhật ký',
      viewLowStockButton = 'Xem sản phẩm tồn thấp',
      lowStockBannerTitle = 'Sản phẩm đang bán dưới hoặc bằng ngưỡng',
      lowStockBannerHint = 'Tính theo tổng tồn khả dụng của từng mã hàng',
      importMoreShort = 'Nhập thêm hàng',
      stockValue = 'Giá trị tồn',
      stocktakeAction = 'Kiểm kê lô này',
      damagedAction = 'Báo hỏng',
      expiredWriteoffAction = 'Hủy lô hết hạn',
      systemStock = 'Tồn hệ thống',
      countedQty = 'Số lượng thực đếm',
      countedQtyHint = 'VD: 11',
      damagedQty = 'Số lượng hỏng / hủy',
      damagedQtyHint = 'VD: 2',
      differenceLabel = 'Chênh lệch',
      requiredReason = 'Lý do bắt buộc',
      reasonHint = 'VD: Kiểm đếm lại, thiếu 1 hộp',
      reasonRequiredError = 'Nhập lý do tối thiểu 3 ký tự.',
      confirmStocktake = 'Xác nhận kiểm kê',
      confirmDamaged = 'Xác nhận báo hỏng',
      confirmWriteoff = 'Xác nhận hủy hết hạn',
      expiredNoAddHint = 'Lô đã hết hạn không thể cộng thêm tồn kho.',
      clearProductFilter = 'Bỏ lọc sản phẩm',
      loadMore = 'Xem thêm';
  static const selectStocktakeBatch = 'Chọn lô kiểm kê',
      selectStocktakeProduct = 'Chọn sản phẩm kiểm kê',
      otherProduct = 'Chọn sản phẩm khác',
      changeBatch = 'Đổi lô',
      stocktakeHint =
          'Đối chiếu mã lô trên bao bì trước khi kiểm đếm. Thứ tự xuất bán tự động chỉ áp dụng tại quầy.',
      noBatches = 'Sản phẩm chưa có lô hàng.',
      adjustmentResult = 'Kết quả điều chỉnh',
      stocktakeRecorded = 'Đã ghi nhận kiểm kê',
      damageRecorded = 'Đã ghi nhận báo hỏng',
      writeoffRecorded = 'Đã ghi nhận hủy lô',
      beforeAdjustment = 'Trước điều chỉnh',
      warehouseAction = 'Về kho hàng',
      overviewAction = 'Về tổng quan',
      productBatchesTitle = 'Lô của sản phẩm',
      expiredBatchTitle = 'Chi tiết lô hết hạn',
      batchMovements = 'Biến động của lô',
      processingHistory = 'Lịch sử xử lý',
      viewMovements = 'Xem nhật ký kho',
      receivedDate = 'Ngày nhập',
      writeoffQuantity = 'Số lượng hủy',
      writeoffValue = 'Giá trị thất thoát',
      writeoffTime = 'Thời điểm hủy',
      writtenOffHint =
          'Lô đã được hủy. Không thể nhập thêm hoặc bán lại từ lô này.',
      availableQuantity = 'khả dụng',
      firstOut = 'Xuất trước',
      lowExpiry = 'Cận hạn';
  static const types = {
    'STOCKTAKE_ADJUST': 'Kiểm kê',
    'DAMAGED': 'Hàng hỏng',
    'EXPIRED_WRITEOFF': 'Hủy hết hạn',
    'IMPORT': 'Nhập lô',
    'RETURN': 'Hoàn hàng',
    'SALE': 'Xuất bán',
  };
  static String balance(int n, String unit) => 'Còn $n $unit'.trim();
  static String lowStockCount(int count) => '$count sản phẩm';
  static String daysLeftLabel(int days) {
    if (days < 0) return 'Đã quá hạn ${-days} ngày';
    if (days == 0) return 'Hết hạn hôm nay';
    return 'Còn $days ngày';
  }

  static String batchRatio(int qty, int? initial, String unit) {
    final total = initial == null ? '$qty' : '$qty / $initial';
    return '$total $unit'.trim();
  }

  static String todayHeading(String day) => 'Hôm nay, $day';
  static String monthHeading(int month, String year) => 'Tháng $month/$year';
}
