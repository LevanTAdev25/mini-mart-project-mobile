# Báo cáo Kiểm tra Nghiệp vụ Toàn hệ thống Backend — Mini Mart

**Mục đích:** Tài liệu bàn giao cho đội Backend rà soát và sửa các lỗi logic nghiệp vụ, lỗ hổng phân quyền (RBAC), rủi ro gian lận nội bộ và sai lệch dữ liệu tài chính/tồn kho trên toàn bộ 3 luồng: **Thu ngân (`CASHIER`)**, **Quản lý (`MANAGER`)**, và **Giám đốc/Quản trị viên (`ADMIN`)**.

**Phạm vi đã kiểm tra:** Toàn bộ mã nguồn Backend (`prisma/schema.prisma`, `src/middlewares/*`, `src/modules/{auth,users,products,inventory,shift,pos,orders,reports}/*`, `src/jobs/expiryWorker.js`, `src/utils/fefo.js`).

---

## Tổng quan mức độ lỗi phát hiện

| Mức độ | Số lượng | Tóm tắt rủi ro chính |
|---|---:|---|
| **Nghiêm trọng (P0)** | 5 | Tự duyệt ca lệch tiền; `CASHIER` tự giảm giá 100%; khóa tài khoản vẫn dùng được 15 phút; `ADMIN` mở ca được nhưng bị cấm checkout; `method: MIXED` làm lệch tiền mặt ca |
| **Cao (P1)** | 6 | Không có đóng ca hộ (`force-close`); `MANAGER` không xem được danh sách thu ngân; hoàn trả đơn làm lệch két ca & thiếu hoàn từng phần; lệch múi giờ UTC vs `+07:00` ở hạn dùng FEFO; doanh thu `top-products` lệch `sales`; báo cáo thiếu thất thoát kho & hoàn trả |
| **Trung bình (P2)** | 5 | `adjust` không bắt buộc lý do & cho cộng vào lô `EXPIRED`; `import` cho nhập lô đã quá hạn & thiếu `unitCost`; `inventory-valuation` tính cả sản phẩm ngừng bán; `orders` thiếu filter `shiftId`/`status`; `products` thiếu tìm kiếm/phân trang & `login` thiếu profile cơ bản |

---

## Phần 1. Kiểm tra Luồng Nhân viên / Thu ngân (`CASHIER`)

### 1.1. [P0] Thu ngân có thể tự giảm giá 100% đơn hàng không cần duyệt
- **Vị trí:** `src/modules/pos/pos.routes.js` (dòng 15), `src/modules/pos/pos.service.js` (dòng 71–73).
- **Lỗi hiện tại:** `POST /api/pos/checkout` cho phép `CASHIER` gửi `discountAmount` từ `0` đến bằng toàn bộ `subtotal` (tổng tiền về `0đ`), không giới hạn tỷ lệ, không bắt buộc lý do, không cần `MANAGER` duyệt.
- **Tác động:** Nhân viên thu đủ tiền mặt của khách nhưng nhập giảm giá 100% trên hệ thống để biển thủ tiền mà két vẫn khớp `0đ`.
- **Cách sửa:** Tách quyền giảm giá (mặc định chỉ `MANAGER`/`ADMIN` được giảm trực tiếp, hoặc giới hạn trần % theo cấu hình cho `CASHIER` và bắt buộc `discountReason`).

### 1.2. [P0] Phương thức thanh toán `MIXED` làm sai lệch tiền mặt ca (`expectedCash`)
- **Vị trí:** `src/modules/pos/pos.routes.js` (dòng 13) vs `src/modules/shift/shift.service.js` (dòng 6–10).
- **Lỗi hiện tại:** `checkoutInput` vẫn chấp nhận `method: 'MIXED'` trong mảng `payments`, nhưng `cashRevenueForShift` chỉ cộng `WHERE method = 'CASH'`. Nếu đơn dùng `method: 'MIXED'`, toàn bộ phần tiền mặt của đơn bị bỏ sót khỏi `expectedCash` → đóng ca chắc chắn bị lệch dương.
- **Ngoài ra:** `payments[].amount` cho phép `>= 0` (chấp nhận dòng thanh toán `0đ` rác).
- **Cách sửa:** Bỏ hẳn `MIXED` khỏi `payments[].method` (chỉ nhận `CASH` và `BANK`; thanh toán kết hợp gửi 2 phần tử `CASH` + `BANK`), đồng thời yêu cầu `amount > 0` (trừ khi `total === 0` thì cho phép mảng `payments: []` hoặc 1 dòng xác nhận rõ ràng).

### 1.3. [P1] Lệch múi giờ UTC vs giờ Việt Nam (`+07:00`) khi kiểm tra hạn dùng & FEFO
- **Vị trí:** `src/modules/inventory/inventory.service.js` (dòng 9), `src/modules/pos/pos.service.js` (dòng 86), `src/jobs/expiryWorker.js` (dòng 5).
- **Lỗi hiện tại:**
  - `todayUtcDate()` và `expiryWorker.js` dùng ngày **UTC** (`new Date().toISOString().slice(0, 10)`).
  - SQL trong `pos.service.js`, `listLowStock`, `getInventoryValuation` dùng `CURRENT_DATE` (UTC trong container Postgres).
  - Trong khi `orders` và `reports` lại tính ngày theo **`Asia/Ho_Chi_Minh (+07:00)`**.
- **Tác động:** Từ **00:00 đến 06:59 sáng giờ Việt Nam**, hệ thống vẫn coi hôm nay là ngày hôm qua → thu ngân vẫn bán được lô đã hết hạn hôm nay, và job hủy hàng hết hạn chạy lúc `01:00` sáng bị lệch 1 ngày.
- **Cách sửa:** Thống nhất toàn bộ ngày nghiệp vụ theo múi giờ `Asia/Ho_Chi_Minh` (`(NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date` trong SQL và hàm `todayVn()` trong JS).

### 1.4. [P2] Thiếu bộ lọc thiết yếu cho Thu ngân khi vận hành ca
- **Vị trí:** `src/modules/orders/order.routes.js`, `src/modules/products/product.routes.js`, `src/modules/auth/auth.service.js`.
- **Bất hợp lý:**
  - `GET /api/orders` không hỗ trợ lọc theo `shiftId` và `status` (`COMPLETED`/`REFUNDED`) → thu ngân không xem riêng danh sách hóa đơn của ca đang mở (đặc biệt khi ca kéo dài qua nửa đêm).
  - `GET /api/products` trả toàn bộ danh mục không phân trang, không có tham số `search` (tìm theo tên/SKU).
  - `POST /api/auth/login` chỉ trả `user: { id, role }`, thiếu `username` và `fullName` khiến client buộc phải gọi thêm `GET /api/auth/me`.

---

## Phần 2. Kiểm tra Luồng Quản lý (`MANAGER`)

### 2.1. [P0] Quản lý có thể tự duyệt ca lệch tiền của chính mình & không có dấu vết phê duyệt
- **Vị trí:** `src/modules/shift/shift.service.js` (`approveShift`, dòng 139–151), `prisma/schema.prisma` (`model Shift`).
- **Lỗi hiện tại:**
  - `approveShift(shiftId)` không nhận `approverId`, không kiểm tra `shift.cashierId !== req.user.id`. Một `MANAGER` (hoặc `ADMIN`) mở ca, bán hàng, đóng ca thiếu tiền rồi tự gọi `POST /api/shifts/approve` để khép ca hợp lệ.
  - Bảng `shifts` không lưu `approvedBy`, `approvedAt`, `approvalNote` → mất hoàn toàn audit trail.
  - Không có luồng từ chối duyệt (`REJECTED`) hay yêu cầu đối soát lại.
- **Cách sửa:** Bắt buộc kiểm tra `shift.cashierId !== actorId` (trả `403` nếu tự duyệt); bổ sung `approved_by`, `approved_at`, `approval_note` vào `shifts`.

### 2.2. [P1] Thiếu cơ chế đóng ca hộ (`force-close`) khi nhân viên nghỉ đột xuất hoặc bị khóa tài khoản
- **Vị trí:** `src/modules/shift/shift.service.js` (`closeShift`, dòng 48–56).
- **Lỗi hiện tại:** `closeShift` bắt buộc `WHERE cashier_id = ${cashierId}` (chỉ chủ ca mới đóng được ca của mình). Nếu thu ngân quên đóng ca rồi nghỉ việc hoặc bị `ADMIN` khóa tài khoản (`isActive: false`), ca đó bị treo ở trạng thái `OPEN` vĩnh viễn.
- **Cách sửa:** Bổ sung API `POST /api/shifts/:id/force-close` dành cho `MANAGER`/`ADMIN` (nhập `actualCash`, bắt buộc `note`, lưu `closed_by`).

### 2.3. [P1] `MANAGER` được lọc lịch sử ca theo nhân viên nhưng bị cấm xem danh sách nhân viên
- **Vị trí:** `src/modules/shift/shift.routes.js` (dòng 29–44) vs `src/modules/users/user.routes.js` (dòng 37).
- **Lỗi hiện tại:** `GET /api/shifts/history?cashierId=...` cho `MANAGER` lọc theo `cashierId`, nhưng toàn bộ `/api/users` khóa cứng `authorize('ADMIN')` → `MANAGER` không có danh sách nhân viên để chọn.
- **Cách sửa:** Cho phép `MANAGER` gọi `GET /api/users` (chỉ đọc, hoặc lọc danh sách nhân viên cơ bản `id, username, fullName, role, isActive`), giữ nguyên quyền tạo/sửa/khóa/reset mật khẩu cho `ADMIN`.

### 2.4. [P1] Hoàn trả hóa đơn (`POST /api/orders/:id/return`) làm sai lệch tiền mặt ca & thiếu hoàn từng phần
- **Vị trí:** `src/modules/orders/order.service.js` (`returnOrder`, dòng 114–189).
- **Lỗi hiện tại:**
  - Cho hoàn đơn thuộc ca đã `CLOSED` hoặc `PENDING_APPROVAL` mà không ghi nhận khoản chi hoàn tiền vào ca hiện tại → số `expectedCash` đã đối soát của ca cũ không còn khớp dữ liệu `orders`.
  - Nếu `MANAGER` hoàn đơn thuộc ca đang `OPEN` của một `CASHIER`, `expectedCash` của `CASHIER` tự tụt xuống dù tiền hoàn có thể được trả bằng chuyển khoản hoặc từ quỹ khác.
  - Chỉ hỗ trợ hoàn **100% cả hóa đơn** (không cho hoàn lẻ từng mặt hàng) và không có giới hạn số ngày hoàn trả.
- **Cách sửa:** Bổ sung `refundMethod` (`CASH`/`BANK`) và `refundShiftId` (bắt buộc nếu hoàn bằng `CASH` để trừ đúng két đang mở của người chi tiền), giữ nguyên dữ liệu lịch sử của ca đã đóng; về dài hạn tách bảng `order_returns` hỗ trợ hoàn từng phần.

### 2.5. [P2] Thiếu kiểm soát chặt ở nghiệp vụ Kho (`import` & `adjust`) và Đơn vị bán
- **Vị trí:** `src/modules/inventory/inventory.service.js`, `src/modules/products/product.routes.js`.
- **Lỗi hiện tại:**
  - `POST /api/inventory/adjust`: `note` đang là tùy chọn → có thể điều chỉnh tăng/giảm tồn kho mà không cần ghi lý do.
  - `POST /api/inventory/adjust` với `STOCKTAKE_ADJUST` cho phép **cộng thêm tồn vào lô đã `EXPIRED`**.
  - `POST /api/inventory/import`: không chặn `expDate <= today` (cho phép nhập lô đã hết hạn vẫn mang trạng thái `ACTIVE`), không chặn trùng `batchCode` trong cùng sản phẩm, và không lưu `unitCost: importPrice` vào `stock_movements` loại `IMPORT`.
  - `products`: không kiểm tra bắt buộc có ít nhất 1 đơn vị bán với `conversion_rate = 1` (đơn vị cơ sở), không cho sửa/xóa đơn vị bán bị nhập nhầm `conversion_rate` (khi chưa phát sinh hóa đơn).

---

## Phần 3. Kiểm tra Luồng Giám đốc / Quản trị viên (`ADMIN`)

### 3.1. [P0] Mâu thuẫn phân quyền `ADMIN` giữa `shifts` và `pos`
- **Vị trí:** `src/modules/shift/shift.routes.js` (dòng 24) vs `src/modules/pos/pos.routes.js` (dòng 19).
- **Lỗi hiện tại:** `ADMIN` được mở ca (`POST /api/shifts/open`) và đóng ca (`POST /api/shifts/close`), nhưng bị chặn **`403`** khi gọi `POST /api/pos/checkout`. Mở ca mà không bán được hàng là trạng thái vô nghĩa.
- **Cách sửa:** Tách rõ vai trò:
  - Hoặc `ADMIN` **không mở/đóng ca** (chỉ giám sát `history`, `pending`, `approve`, `force-close`),
  - Hoặc nếu cho `ADMIN` đứng quầy trong cửa hàng nhỏ thì phải mở cả `POST /api/pos/checkout` cho `ADMIN`. *(Khuyến nghị tách bạch: `ADMIN` chỉ giám sát & phê duyệt; nếu muốn bán hàng thì dùng tài khoản hoặc bật rõ ràng cả hai).*

### 3.2. [P0] Khóa tài khoản (`isActive: false`) & đổi quyền (`role`) không có hiệu lực ngay lập tức
- **Vị trí:** `src/middlewares/auth.js` (dòng 1–20), `src/modules/users/user.service.js` (dòng 60–68).
- **Lỗi hiện tại:** Khi `ADMIN` khóa tài khoản hoặc hạ quyền nhân viên, BE chỉ xóa `refreshToken` nhưng `auth.js` vẫn tin hoàn toàn vào JWT stateless. Nhân viên bị sa thải/khóa vẫn tiếp tục bán hàng, điều chỉnh kho hoặc duyệt ca trong **tối đa 15 phút** cho đến khi `accessToken` hết hạn.
- **Cách sửa:** Kiểm tra `isActive` và `role` (hoặc `tokenVersion`) từ Redis/DB trong middleware `auth.js` (có cache ngắn theo `userId` và invalidate ngay khi `PATCH /users/:id` hoặc `reset-password` chạy).

### 3.3. [P1] Số liệu doanh thu giữa `top-products` và `sales` bị lệch nhau khi có giảm giá
- **Vị trí:** `src/modules/reports/report.service.js` (`getSalesReport` dòng 47 vs `getTopProducts` dòng 85).
- **Lỗi hiện tại:**
  - `getSalesReport` tính doanh thu theo `SUM(orders.total)` (**sau giảm giá**).
  - `getTopProducts` tính doanh thu theo `SUM(order_items.line_total)` (**trước giảm giá**).
- **Tác động:** Giám đốc đối chiếu tổng doanh thu trong báo cáo sản phẩm bán chạy với báo cáo doanh thu chung sẽ thấy **lệch số** mỗi khi có đơn áp dụng `discountAmount`.
- **Cách sửa:** Ghi rõ tên field `grossRevenue` (trước giảm giá) hoặc phân bổ `discountTotal` theo tỷ trọng từng dòng item khi tính doanh thu thực (`netRevenue`).

### 3.4. [P1] Báo cáo tài chính cho Giám đốc bỏ sót thất thoát kho & tổng hoàn trả
- **Vị trí:** `src/modules/reports/report.service.js`.
- **Lỗi hiện tại:**
  - `getSalesReport` chỉ tính `grossProfit = revenue - cogs` trên đơn `COMPLETED`, **không thể hiện chi phí thất thoát** từ `EXPIRED_WRITEOFF` (hàng hết hạn), `DAMAGED` (hàng hỏng), `STOCKTAKE_ADJUST` (kiểm kê âm) và **không thống kê số đơn/tổng tiền `REFUNDED`**.
  - Giám đốc nhìn báo cáo sẽ thấy lợi nhuận cao giả tạo dù kho bị hủy/hỏng nhiều hàng.
- **Cách sửa:** Bổ sung thêm các chỉ số tổng hợp trong báo cáo tài chính (hoặc 1 endpoint riêng): `refundedOrderCount`, `refundedAmount`, `inventoryLossValue` (tính từ `stock_movements` loại `EXPIRED_WRITEOFF`, `DAMAGED`, `STOCKTAKE_ADJUST` âm × `unit_cost`), và `netProfitEstimate`.

### 3.5. [P2] Báo cáo định giá tồn kho (`inventory-valuation`) tính cả sản phẩm đã ngừng bán
- **Vị trí:** `src/modules/reports/report.service.js` (dòng 112–125).
- **Lỗi hiện tại:** `getInventoryValuation` lọc lô `ACTIVE` còn hạn nhưng **không lọc `p.is_active = true`**, trong khi `listLowStock` và `pos/checkout` đều chỉ coi sản phẩm `is_active = true` là hàng đang bán được.
- **Cách sửa:** Tách rõ hoặc thêm filter `includeInactive` (mặc định chỉ tính hàng `is_active = true`, hoặc tách riêng tổng giá trị tồn của hàng đang bán vs hàng ngừng kinh doanh).

### 3.6. [P2] Thiếu Audit Log cho các thao tác quản trị nhạy cảm của `ADMIN`
- **Vị trí:** `src/modules/users/user.service.js`.
- **Lỗi hiện tại:** Tạo nhân viên, khóa tài khoản, đổi role (`CASHIER` ↔ `MANAGER`), reset mật khẩu đều không ghi lại lịch sử (`actorId`, `targetId`, `action`, `before/after`, `timestamp`). Khi xảy ra sự cố phân quyền hoặc tranh chấp nội bộ, Giám đốc không có nhật ký để kiểm tra.
