# Tài liệu Hệ thống hóa & Nghiệp vụ Chuẩn — Mini Mart Backend

**Phiên bản:** Chuẩn hóa bàn giao cho Backend  
**Mục tiêu:** Định nghĩa rõ mục đích cốt lõi của hệ thống Mini Mart, chuẩn hóa mô hình phân quyền 3 cấp (`CASHIER` / `MANAGER` / `ADMIN`), và chốt quy tắc nghiệp vụ chuẩn cho từng phân hệ sau khi đã khắc phục toàn bộ lỗi logic ở `docs/business-logic-audit.md`.

---

## 1. Mục đích cốt lõi của hệ thống Mini Mart

Hệ thống Mini Mart được xây dựng để giải quyết **5 bài toán vận hành thực tế** của một cửa hàng tiện lợi / siêu thị mini:

1. **Bán hàng tại quầy (POS) nhanh, chính xác, chống trùng đơn:** Quét mã vạch, bán linh hoạt theo nhiều đơn vị tính (chai / lốc / thùng) dùng chung một nguồn tồn kho cơ sở, chống gửi trùng khi rớt mạng (`Idempotency-Key`).
2. **Kiểm soát tồn kho theo lô & hạn sử dụng (FEFO):** Tự động xuất kho theo nguyên tắc *hết hạn trước – xuất trước*, tự động loại bỏ/hủy lô quá hạn, cảnh báo hàng sắp hết hạn và hàng dưới ngưỡng tồn tối thiểu, ghi sổ nhật ký mọi biến động kho (`stock_movements`).
3. **Kiểm soát tiền mặt chặt chẽ theo ca làm việc (Shift):** Tách bạch trách nhiệm tiền mặt từng thu ngân theo từng ca (`OPEN` → `CLOSED` / `PENDING_APPROVAL`), bắt buộc giải trình và có người khác phê duyệt khi lệch két.
4. **Hậu mãi & kiểm soát thất thoát:** Hỗ trợ hoàn trả hóa đơn có kiểm soát quyền và dòng tiền, kiểm kê/báo hỏng có lý do và dấu vết người thực hiện.
5. **Báo cáo kinh doanh minh bạch theo thời gian thực:** Theo dõi doanh thu, giá vốn (COGS theo đúng giá nhập của lô đã bán), lợi nhuận gộp, thất thoát kho, top sản phẩm bán chạy và giá trị tồn kho.

---

## 2. Mô hình Vai trò & Nguyên tắc Phân quyền (RBAC 3 cấp)

| Vai trò | Định nghĩa trong cửa hàng | Trách nhiệm chính | Giới hạn kiểm soát nội bộ |
|---|---|---|---|
| **`CASHIER`** *(Thu ngân)* | Nhân viên đứng quầy bán hàng | Mở/đóng ca của mình; tra cứu sản phẩm/mã vạch; tạo đơn thanh toán POS; xem đơn & lịch sử ca của chính mình | Không được xem/sửa ca và đơn của người khác; không được sửa giá/sản phẩm/kho; không được tự giảm giá vượt trần; không được hoàn trả đơn; không được xem báo cáo |
| **`MANAGER`** *(Quản lý cửa hàng)* | Quản lý vận hành trực tiếp tại cửa hàng | Mọi thao tác quầy khi thay ca; quản lý danh mục sản phẩm/đơn vị/giá; nhập kho, kiểm kê, báo hỏng, hủy lô hết hạn; hoàn trả hóa đơn; xem lịch sử ca/đơn toàn cửa hàng; **duyệt ca lệch tiền của nhân viên khác**; đóng ca hộ; xem báo cáo vận hành | **Không được tự duyệt ca lệch tiền của chính mình**; không được tạo/sửa/khóa/reset mật khẩu tài khoản nhân viên |
| **`ADMIN`** *(Giám đốc / Chủ cửa hàng)* | Chủ sở hữu & quản trị cấp cao | Quản lý toàn bộ nhân sự (`create`, `update`, `lock`, `change role`, `reset password`); xem toàn bộ báo cáo tài chính/lợi nhuận/xuất Excel/định giá tồn kho; giám sát toàn bộ kho, đơn hàng, ca làm; **duyệt ca lệch tiền của cả `CASHIER` và `MANAGER`**; đóng ca hộ | Không tự khóa hoặc hạ quyền chính mình; không sửa/khóa tài khoản `ADMIN` khác; không tự duyệt ca của chính mình (nếu được cấp quyền bán hàng) |

> **Quyết định cần chốt cho `ADMIN` ở quầy POS:**
> - **Phương án khuyến nghị (Tách bạch chuẩn doanh nghiệp):** `ADMIN` chỉ giám sát, duyệt ca, đóng ca hộ và xem báo cáo — **không** mở/đóng ca (`open`/`close`/`current`) và **không** gọi `pos/checkout`.
> - **Phương án thay thế (Cửa hàng nhỏ chủ tự đứng quầy):** Mở **cả hai** `shifts` (`open`/`close`/`current`) và `pos/checkout` cho `ADMIN` — tuyệt đối không để tình trạng nửa vời (mở ca được nhưng bị cấm bán hàng).

---

## 3. Ma trận Phân quyền Chuẩn theo Endpoint

| Module | Endpoint | `CASHIER` | `MANAGER` | `ADMIN` | Quy tắc nghiệp vụ bắt buộc |
|---|---|:---:|:---:|:---:|---|
| **System** | `GET /health` | Công khai | Công khai | Công khai | Kiểm tra server + PostgreSQL |
| **Auth** | `POST /api/auth/login` | Công khai | Công khai | Công khai | Rate limit; trả `accessToken`, `refreshToken`, `user { id, username, fullName, role }` |
| | `POST /api/auth/refresh` | Công khai | Công khai | Công khai | Rotate refresh token (1 lần dùng); chặn nếu user đã `isActive = false` |
| | `POST /api/auth/logout` | Công khai | Công khai | Công khai | Thu hồi 1 refresh token |
| | `GET /api/auth/me` | Có | Có | Có | Trả hồ sơ cá nhân |
| | `POST /api/auth/change-password` | Có | Có | Có | Đổi MK + thu hồi toàn bộ refresh token + tăng `tokenVersion` |
| | `POST /api/auth/logout-all` | Có | Có | Có | Thu hồi mọi phiên + tăng `tokenVersion` |
| **Users** | `GET /api/users` | Không | **Chỉ đọc (rút gọn)** | Đầy đủ | `MANAGER` cần danh sách nhân viên để lọc lịch sử ca theo `cashierId` |
| | `POST /api/users` | Không | Không | Có | Chỉ tạo `CASHIER` hoặc `MANAGER`; ghi audit log |
| | `PATCH /api/users/:id` | Không | Không | Có | Khóa/đổi role **có hiệu lực ngay** (tăng `tokenVersion` + xóa refresh token); ghi audit log |
| | `PATCH /api/users/:id/reset-password` | Không | Không | Có | Thu hồi mọi phiên ngay lập tức; ghi audit log |
| **Products** | `GET /api/products` | Chỉ `is_active=true` | `true` & `false` | `true` & `false` | Hỗ trợ thêm `search`, `page`, `pageSize` |
| | `GET /api/products/barcode/:barcode` | Có | Có | Có | Chỉ trả sản phẩm đang bán + tồn khả dụng live |
| | `POST /api/products` | Không | Có | Có | Bắt buộc có ít nhất 1 đơn vị bán với `conversion_rate = 1` |
| | `PATCH /api/products/:productId` | Không | Có | Có | Sửa SKU, tên, ngưỡng tồn, bật/tắt bán |
| | `POST /api/products/:productId/units` | Không | Có | Có | Thêm đơn vị bán mới, kiểm tra trùng barcode |
| | `PATCH /api/products/:productId/units/:unitId` | Không | Có | Có | Sửa tên, barcode, giá bán |
| **Inventory** | `POST /api/inventory/import` | Không | Có | Có | Chặn `expDate <= todayVn`; chặn trùng `(productId, batchCode)`; ghi `unitCost` vào `stock_movements` |
| | `GET /api/inventory/batches` | Không | Có | Có | Lọc theo `productId`, `status`, `expiringInDays` (theo múi giờ VN) |
| | `GET /api/inventory/low-stock` | Không | Có | Có | Sản phẩm `isActive = true` có tồn khả dụng `<= min_stock_threshold` |
| | `POST /api/inventory/adjust` | Không | Có | Có | **Bắt buộc `note`**; chặn cộng tồn vào lô `EXPIRED` |
| | `GET /api/inventory/movements` | Không | Có | Có | Nhật ký kiểm toán xuất/nhập/điều chỉnh |
| **Shifts** | `POST /api/shifts/open` | Có | Có | *Theo mục 2* | 1 tài khoản tối đa 1 ca `OPEN` |
| | `GET /api/shifts/current` | Có | Có | *Theo mục 2* | Trả ca đang mở + `expectedCash` tính từ đơn `COMPLETED` (tiền mặt) trừ hoàn tiền mặt trong ca |
| | `POST /api/shifts/close` | Có | Có | *Theo mục 2* | Lệch tiền (`variance !== 0`) bắt buộc `note` → chuyển `PENDING_APPROVAL`; khớp → `CLOSED` |
| | `POST /api/shifts/:id/force-close` *(Mới)* | Không | Có | Có | Đóng ca hộ nhân viên khi nghỉ đột xuất / bị khóa; bắt buộc `note`, lưu `closedBy` |
| | `GET /api/shifts/history` | Chỉ ca của mình | Toàn cửa hàng | Toàn cửa hàng | Lọc theo `status`, `cashierId`, phân trang |
| | `GET /api/shifts/pending` | Không | Có | Có | Danh sách ca lệch tiền chờ duyệt |
| | `POST /api/shifts/approve` | Không | **Có (trừ ca mình)** | **Có (trừ ca mình)** | Chặn tự duyệt (`403`); lưu `approvedBy`, `approvedAt`, `approvalNote` |
| **POS** | `POST /api/pos/checkout` | Có | Có | *Theo mục 2* | Chỉ nhận `CASH` / `BANK` (bỏ `MIXED`); kiểm soát quyền `discountAmount`; FEFO theo ngày VN; `Idempotency-Key` |
| **Orders** | `GET /api/orders` | Chỉ đơn của mình | Toàn cửa hàng | Toàn cửa hàng | Hỗ trợ lọc `from`, `to`, **`shiftId`**, **`status`** |
| | `GET /api/orders/:id` | Chỉ đơn của mình | Toàn cửa hàng | Toàn cửa hàng | Chi tiết sản phẩm, đơn vị, thanh toán |
| | `POST /api/orders/:id/return` | Không | Có | Có | Ghi `refundMethod` (`CASH`/`BANK`), `refundShiftId` (nếu hoàn tiền mặt), hoàn kho đúng lô gốc (giữ nguyên `EXPIRED`) |
| **Reports** | `GET /api/reports/sales` | Không | Có | Có | Doanh thu, giá vốn, lợi nhuận gộp + tổng hoàn trả & thất thoát kho |
| | `GET /api/reports/sales/export` | Không | Có | Có | Xuất Excel `.xlsx` khớp số liệu `sales` |
| | `GET /api/reports/top-products` | Không | Có | Có | Nêu rõ doanh thu trước/sau giảm giá để khớp `sales` |
| | `GET /api/reports/inventory-valuation` | Không | Có | Có | Mặc định tính sản phẩm `isActive = true` (có tùy chọn xem cả ngừng bán) |

---

## 4. Quy chuẩn Nghiệp vụ Chi tiết theo từng Phân hệ

### 4.1. Xác thực, Phiên làm việc & Bảo mật (`Auth` & `Users`)
- **Múi giờ chuẩn:** Mọi logic ngày/hạn dùng/báo cáo thống nhất theo **`Asia/Ho_Chi_Minh (+07:00)`**.
- **Hiệu lực tức thì khi khóa / đổi quyền / đổi mật khẩu:**
  - Thêm cột `token_version INT NOT NULL DEFAULT 0` vào bảng `users` (nhúng `tv` vào JWT access token).
  - Trong `auth.js`: đối chiếu `isActive === true` và `user.tokenVersion === claims.tv` (cache nhẹ theo `userId` trên Redis 30–60s và xóa cache ngay khi `PATCH /users/:id`, `reset-password`, `change-password`, `logout-all` chạy).
  - Khi bị khóa hoặc đổi vai trò, token cũ bị từ chối `401` ngay lập tức.
- **Xoay vòng Refresh Token:** Mỗi lần gọi `POST /api/auth/refresh` cấp cặp `accessToken` + `refreshToken` mới và hủy token cũ trong transaction (đã có — giữ nguyên).
- **Nhật ký quản trị (`audit_logs`):** Ghi nhận mọi thao tác tạo user, đổi role, khóa/mở khóa, reset mật khẩu (`actorId`, `action`, `targetType`, `targetId`, `metadata`, `createdAt`).

### 4.2. Danh mục Sản phẩm & Đơn vị bán (`Products`)
- Mỗi sản phẩm có 1 `base_unit` (đơn vị nhỏ nhất để quản lý tồn kho: `chai`, `lon`, `gói`, `hộp`) và tối thiểu 1 `product_unit` có `conversion_rate = 1`.
- Mọi đơn vị bán khác (lốc, thùng) quy đổi theo hệ số nguyên dương (`conversion_rate > 1`), dùng chung một quỹ tồn kho `available_base_qty`.
- Đổi giá bán ở `PATCH /units/:unitId` chỉ áp dụng cho đơn hàng mới; hóa đơn cũ giữ nguyên `unitPrice` đã lưu.
- Ngừng kinh doanh (`is_active: false`) ẩn sản phẩm khỏi bán hàng/tra cứu barcode nhưng giữ nguyên lịch sử hóa đơn và kho; có thể mở bán lại qua danh sách `?is_active=false`.

### 4.3. Quản lý Kho theo Lô & FEFO (`Inventory` & `Expiry Job`)
- **Nhập kho (`IMPORT`):**
  - Chỉ nhập cho sản phẩm `isActive = true`.
  - Nếu có `mfgDate` và `expDate`: bắt buộc `mfgDate <= expDate`.
  - Nếu có `expDate`: bắt buộc `expDate > todayVn` (không cho nhập lô đã quá hạn vào trạng thái `ACTIVE`).
  - Không cho trùng `(productId, batchCode)` để tránh nhầm lẫn khi truy vết và kiểm kê.
  - Ghi `stock_movements` loại `IMPORT` đầy đủ `unitCost = importPrice`.
- **Xuất bán tự động (FEFO):**
  - Chỉ trừ từ lô thỏa mãn: `status = 'ACTIVE'`, `remaining_qty > 0`, và `(expiry_date IS NULL OR expiry_date > todayVn)`.
  - Thứ tự ưu tiên: `expiry_date ASC NULLS LAST, id ASC`.
  - Khóa hàng (`SELECT ... FOR UPDATE`) theo thứ tự `product_id, expiry_date, id` để tránh deadlock và bán âm kho khi nhiều quầy chốt đơn cùng lúc.
- **Điều chỉnh kho (`STOCKTAKE_ADJUST`, `DAMAGED`, `EXPIRED_WRITEOFF`):**
  - **Bắt buộc nhập `note`** (tối thiểu 3–5 ký tự) nêu rõ lý do.
  - `DAMAGED` và `EXPIRED_WRITEOFF` bắt buộc `qtyChange < 0`.
  - **Cấm cộng tồn (`qtyChange > 0`) vào lô đang ở trạng thái `EXPIRED`.**
- **Job hủy lô hết hạn hằng đêm (`01:00` giờ VN):**
  - Quét các lô `status = 'ACTIVE'` có `expiry_date <= todayVn` → đổi `status = 'EXPIRED'`, đặt `remaining_qty = 0`, ghi `stock_movements` loại `EXPIRED_WRITEOFF` kèm `unitCost = importPrice`.

### 4.4. Quản lý Ca thu ngân (`Shifts`)
- **Vòng đời ca chuẩn:**
  ```text
  OPEN ──(đóng ca, variance = 0)──────────────────────────► CLOSED
    │
    ├──(đóng ca, variance ≠ 0, bắt buộc note)──► PENDING_APPROVAL ──(người khác duyệt)──► CLOSED
    │
    └──(quản lý/admin đóng ca hộ, bắt buộc note)──► CLOSED hoặc PENDING_APPROVAL (tùy variance)
  ```
- **Công thức tiền mặt kỳ vọng (`expectedCash`):**
  ```text
  expectedCash = openingCash
               + SUM(payments.amount WHERE method = 'CASH' AND order.shiftId = shift.id AND order.status = 'COMPLETED')
               - SUM(cashRefunds WHERE refundShiftId = shift.id)
  ```
- **Nguyên tắc kiểm soát chéo (Four-Eyes Principle):**
  - Người duyệt ca (`approvedBy`) **bắt buộc khác** chủ ca (`cashierId`).
  - Lưu đầy đủ `approvedBy`, `approvedAt`, `approvalNote` vào bảng `shifts`.
  - Khi thu ngân bị khóa tài khoản hoặc vắng mặt, `MANAGER`/`ADMIN` dùng `force-close` để khép ca và ghi nhận `closedBy`.

### 4.5. Bán hàng tại quầy (`POS Checkout`)
- Bắt buộc có ca `OPEN` thuộc tài khoản gọi API.
- **Thanh toán (`payments`):**
  - Chỉ chấp nhận `method` là `CASH` hoặc `BANK` (**loại bỏ `MIXED`**). Thanh toán kết hợp gửi 2 dòng: 1 dòng `CASH` và 1 dòng `BANK`.
  - Mỗi dòng thanh toán có `amount > 0` và `SUM(payments.amount) === total` (trừ trường hợp đặc biệt `total === 0`).
- **Giảm giá (`discountAmount`):**
  - Kiểm soát theo vai trò: `CASHIER` bị giới hạn trần giảm giá (VD: tối đa `0%` hoặc `5%` tùy cấu hình cửa hàng); vượt trần chỉ `MANAGER`/`ADMIN` được phép áp dụng và phải lưu `discountReason`.
- **Chống trùng giao dịch (`Idempotency-Key`):** Giữ nguyên cơ chế khóa `pg_advisory_xact_lock` + `checkoutFingerprint` SHA-256 (cùng key + cùng payload → trả lại đơn cũ; cùng key + khác payload → trả `409`).

### 4.6. Hóa đơn & Hoàn trả (`Orders`)
- **Tra cứu:** Hỗ trợ lọc `from`, `to`, `shiftId`, `status` (`COMPLETED` / `REFUNDED`). `CASHIER` chỉ thấy đơn của mình; `MANAGER`/`ADMIN` thấy toàn cửa hàng.
- **Hoàn trả (`POST /api/orders/:id/return`):**
  - Chỉ `MANAGER`/`ADMIN` được thực hiện, bắt buộc nhập lý do (`note`) và phương thức hoàn tiền (`refundMethod: CASH | BANK`).
  - Nếu `refundMethod = CASH`, bắt buộc gắn `refundShiftId` (một ca đang `OPEN`) để trừ đúng két tiền mặt đang hoạt động — **không làm biến dạng số liệu `expectedCash` của các ca đã `CLOSED` trước đó**.
  - Cộng tồn kho trả về đúng các lô đã xuất bán; nếu lô đó đã `EXPIRED` thì **giữ nguyên `status = 'EXPIRED'`** để không bán lại hàng hết hạn; ghi `stock_movements` loại `RETURN`.

### 4.7. Báo cáo & Chỉ số tài chính (`Reports`)
- **Báo cáo doanh thu & lợi nhuận (`sales` & `sales/export`):**
  - Nhóm theo `day` / `month` (giờ VN) hoặc `shift`.
  - Bổ sung bên cạnh `revenue`, `cogs`, `grossProfit`: số đơn & giá trị hoàn trả (`refundedCount`, `refundedTotal`) và tổng giá trị thất thoát kho trong kỳ (`inventoryLoss` từ `EXPIRED_WRITEOFF`, `DAMAGED`, `STOCKTAKE_ADJUST < 0`).
- **Top sản phẩm (`top-products`):** Làm rõ `grossRevenue` (trước giảm giá) vs `netRevenue` (đã phân bổ giảm giá) để đối chiếu khớp với `sales`.
- **Định giá tồn kho (`inventory-valuation`):** Mặc định chỉ tính sản phẩm `isActive = true` có lô `ACTIVE` và `expiry_date > todayVn`; hỗ trợ tùy chọn xem riêng tồn kho hàng đã ngừng kinh doanh.

---

## 5. Checklist Thay đổi Kỹ thuật Bàn giao cho Backend

### 5.1. Thay đổi Prisma Schema (`prisma/schema.prisma`) & Migration
- [ ] Bảng `users`: thêm `tokenVersion Int @default(0) @map("token_version")`.
- [ ] Bảng `shifts`: thêm `closedBy Int? @map("closed_by")`, `approvedBy Int? @map("approved_by")`, `approvedAt DateTime? @map("approved_at") @db.Timestamptz`, `approvalNote String? @map("approval_note")`.
- [ ] Bảng `orders`: thêm `discountReason String? @map("discount_reason")`, `refundMethod String? @map("refund_method") @db.VarChar(20)`, `refundShiftId Int? @map("refund_shift_id")`, `refundedBy Int? @map("refunded_by")`, `refundedAt DateTime? @map("refunded_at") @db.Timestamptz`.
- [ ] Bảng `inventory_batches`: thêm ràng buộc `@@unique([productId, batchCode])` (sau khi rà soát dữ liệu hiện có).
- [ ] *(Khuyến nghị)* Thêm bảng `audit_logs` cho các thao tác quản trị nhân sự.

### 5.2. Thay đổi Logic & Validation
- [ ] `src/middlewares/auth.js`: xác thực `isActive` + `tokenVersion` (qua Redis cache + invalidate khi cập nhật user/đổi mật khẩu).
- [ ] `src/modules/shift/`: chặn tự duyệt ca (`shift.cashierId === req.user.id` → `403`); lưu `approvedBy/approvedAt/approvalNote`; thêm `POST /api/shifts/:id/force-close`; chốt đồng bộ quyền `ADMIN` với `pos.routes.js`.
- [ ] `src/modules/pos/`: bỏ `MIXED` khỏi `payments[].method`; yêu cầu `amount > 0`; giới hạn quyền/trần `discountAmount`.
- [ ] `src/modules/users/`: mở quyền `GET /api/users` (chỉ đọc) cho `MANAGER`; tăng `tokenVersion` khi khóa/đổi role/reset password.
- [ ] `src/modules/inventory/` & `src/jobs/expiryWorker.js`: thống nhất ngày `Asia/Ho_Chi_Minh`; bắt buộc `note` khi `adjust`; chặn cộng tồn vào lô `EXPIRED`; chặn nhập lô `expDate <= todayVn`; ghi `unitCost` khi `IMPORT`.
- [ ] `src/modules/orders/`: thêm filter `shiftId`, `status` ở `GET /api/orders`; cập nhật `returnOrder` ghi nhận `refundMethod` & `refundShiftId` không làm lệch ca đã đóng.
- [ ] `src/modules/reports/`: đồng nhất doanh thu `top-products` với `sales`; bổ sung chỉ số hoàn trả & thất thoát kho; lọc `isActive = true` ở `inventory-valuation`.
- [ ] `src/modules/auth/auth.service.js`: trả thêm `username`, `fullName` trong `POST /api/auth/login`.
- [ ] `src/modules/products/`: yêu cầu tối thiểu 1 unit có `conversion_rate = 1`; thêm `search`/`page`/`pageSize` cho `GET /api/products`.
