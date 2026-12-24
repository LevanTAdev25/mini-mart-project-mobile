# Tài liệu Đối chiếu API Cũ vs Mới — Bàn giao cho Frontend (FE)

**Cập nhật:** 24/12/2026 (đối chiếu trực tiếp từ mã nguồn BE hiện tại ở nhánh `master` so với bản cũ trước refactor)  
**Mục đích:** Giúp đội FE nắm chính xác **API nào đổi cấu trúc response/request (Breaking Changes)** khiến dữ liệu không đổ ra hoặc lỗi `400`/`401`/`403`, đồng thời liệt kê đầy đủ **toàn bộ đầu API hiện hành** (cũ, đã sửa, và mới thêm).

---

## Phần 1. Các thay đổi PHÁ VỠ TƯƠNG THÍCH (Breaking Changes) — FE cần sửa NGAY

> **Lưu ý chung:** Nhiều route dùng `z.strictObject` — nếu FE gửi thêm query/field lạ không có trong spec, BE sẽ trả `400 Bad Request`.

### 1.1. `GET /api/products` — Đổi từ mảng `[]` sang Object phân trang `{ rows, page, pageSize, hasMore }`
> **Đây là nguyên nhân phổ biến nhất khiến danh sách sản phẩm trên FE không hiển thị được.**

| | Bản cũ | Bản mới (Hiện tại) |
|---|---|---|
| **Query** | `?is_active=true` | `?is_active=true&search=...&page=1&pageSize=20` *(strict — không chấp nhận tham số lạ)* |
| **Response `200`** | `[ { id, sku, name, base_unit, min_stock_threshold, available_base_qty, units } ]` | `{ "rows": [ ... ], "page": 1, "pageSize": 20, "hasMore": false }` |
| **FE cần sửa** | Đọc trực tiếp `res.data` như mảng | Đổi sang đọc **`res.data.rows`**, bổ sung phân trang (`page`, `pageSize`, `hasMore`) và ô tìm kiếm (`search`) |

---

### 1.2. `POST /api/auth/change-password` — Đổi từ `204` sang `200` trả cặp token mới
| | Bản cũ | Bản mới (Hiện tại) |
|---|---|---|
| **Response** | `204 No Content` (token cũ vẫn dùng tiếp) | `200 OK` với `{ "accessToken": "...", "refreshToken": "..." }` |
| **Tác động** | — | Token cũ bị **thu hồi ngay lập tức (`401`)** sau khi đổi mật khẩu |
| **FE cần sửa** | Không lưu lại token | **Bắt buộc cập nhật `accessToken` và `refreshToken` mới** vào localStorage/SecureStorage sau khi đổi mật khẩu thành công |

---

### 1.3. `POST /api/pos/checkout` — Bỏ `MIXED`, yêu cầu `amount > 0`, siết giảm giá
| | Bản cũ | Bản mới (Hiện tại) |
|---|---|---|
| **`payments[].method`** | `'CASH' \| 'BANK' \| 'MIXED'` | Chỉ còn **`'CASH' \| 'BANK'`** *(bỏ `MIXED`; thanh toán kết hợp gửi 2 dòng: 1 `CASH` + 1 `BANK`)* |
| **`payments[].amount`** | `>= 0`, `payments` bắt buộc `min(1)` | **`> 0`**; nếu đơn `total === 0` thì gửi **`payments: []`** |
| **`discountAmount` & `discountReason`** | `CASHIER` tự giảm tùy ý, không cần lý do | Nếu `discountAmount > 0`: **bắt buộc gửi `discountReason`** (thiếu → `400`). `CASHIER` bị chặn giảm vượt `CASHIER_MAX_DISCOUNT_PERCENT` (mặc định **`0%`** → `403`) |

```json
// Request mới hợp lệ (ví dụ thanh toán kết hợp tiền mặt + chuyển khoản)
{
  "shiftId": 12,
  "items": [{ "unit_id": 1, "qty": 2 }],
  "payments": [
    { "method": "CASH", "amount": 50000 },
    { "method": "BANK", "amount": 30000 }
  ],
  "discountAmount": 5000,
  "discountReason": "Khách hàng thân thiết"
}
```

---

### 1.4. `POST /api/orders/:id/return` — Bắt buộc `note`, `refundMethod` và `refundShiftId`
| | Bản cũ | Bản mới (Hiện tại) |
|---|---|---|
| **Request Body** | `{ "note": "..." }` *(tùy chọn, có thể rỗng `{}`)* | **Bắt buộc:** `{ "note": "... (>=3 ký tự)", "refundMethod": "CASH" \| "BANK", "refundShiftId": 12 }` |
| **Quy tắc `CASH`** | Không yêu cầu ca hoàn | Khi `refundMethod === "CASH"`, **bắt buộc gửi `refundShiftId`** là ca đang `OPEN` của chính người thao tác |
| **Lưu ý cho `ADMIN`** | — | Vì `ADMIN` không được mở ca nên **trên UI chỉ cho `ADMIN` chọn `refundMethod = "BANK"`**; hoàn `CASH` do `MANAGER` đang mở ca thực hiện |
| **Response `200`** | `{ orderId, status, restoredMovements }` | `{ orderId, status, refundMethod, refundShiftId, restoredMovements }` |

---

### 1.5. `POST /api/inventory/adjust` — Bắt buộc lý do (`note`) & chặn cộng lô hết hạn
| | Bản cũ | Bản mới (Hiện tại) |
|---|---|---|
| **`note`** | Tùy chọn (`optional`) | **Bắt buộc tối thiểu 3 ký tự** (thiếu hoặc `< 3` → `400`) |
| **Lô `EXPIRED`** | Cho phép `STOCKTAKE_ADJUST` cộng tồn (`qtyChange > 0`) | **Chặn `400`** nếu `qtyChange > 0` trên lô `EXPIRED` hoặc đã quá hạn theo ngày VN |

---

### 1.6. `POST /api/inventory/import` — Chặn lô quá hạn & trùng mã lô
| | Bản cũ | Bản mới (Hiện tại) |
|---|---|---|
| **`expDate`** | Chấp nhận cả ngày `<= hôm nay` | **Chặn `400`** nếu `expDate <= hôm nay (giờ VN)` |
| **`batchCode`** | Cho nhập trùng trong cùng sản phẩm | **Chặn `409`** nếu trùng `(productId, batchCode)` |

---

### 1.7. `POST /api/products` — Bắt buộc có đơn vị cơ sở (`conversion_rate = 1`)
| | Bản cũ | Bản mới (Hiện tại) |
|---|---|---|
| **`units`** | Chỉ cần `min(1)` phần tử | Mảng `units` **bắt buộc có ít nhất 1 đơn vị với `conversion_rate === 1`** (thiếu → `400`) |

---

### 1.8. Quyền `ADMIN` ở `Shifts` & Chặn tự duyệt ca
| Endpoint | Bản cũ | Bản mới (Hiện tại) |
|---|---|---|
| `GET /api/shifts/current` | `CASHIER`, `MANAGER`, `ADMIN` | Chỉ **`CASHIER`, `MANAGER`** (`ADMIN` → `403`) |
| `POST /api/shifts/open` | `CASHIER`, `MANAGER`, `ADMIN` | Chỉ **`CASHIER`, `MANAGER`** (`ADMIN` → `403`) |
| `POST /api/shifts/close` | `CASHIER`, `MANAGER`, `ADMIN` | Chỉ **`CASHIER`, `MANAGER`** (`ADMIN` → `403`) |
| `POST /api/shifts/approve` | Body `{ shiftId }`, cho tự duyệt | Body `{ shiftId, note? }`, **chặn tự duyệt ca của chính mình (`403`)**; trả thêm `approvedBy`, `approvedAt`, `approvalNote` |

---

## Phần 2. Các thay đổi MỞ RỘNG (Non-breaking — thêm field / filter / quyền mới)

FE không bị crash bởi các mục này, nhưng nên cập nhật để tận dụng dữ liệu mới:

| Endpoint | Thay đổi mới so với bản cũ |
|---|---|
| `POST /api/auth/login` | `user` trả thêm `username` và `fullName`: `{ id, username, fullName, role }` (FE không cần gọi thêm `/api/auth/me` ngay sau login). |
| `GET /api/users` | Mở thêm quyền cho **`MANAGER`** (chỉ đọc) để hiển thị dropdown lọc nhân viên trong lịch sử ca. |
| `GET /api/orders` | Thêm query filter **`shiftId`** và **`status`** (`PENDING_PAYMENT \| COMPLETED \| REFUNDED \| CANCELLED`). Mỗi dòng trả thêm `discountReason`, `refundMethod`, `refundShiftId`, `refundedBy`, `refundedAt`. |
| `GET /api/orders/:id` | Trả thêm `discountReason`, `refundMethod`, `refundShiftId`, `refundedBy`, `refundedAt`. |
| `GET /api/shifts/history` | Mỗi dòng trả thêm `closedBy`, `approvedBy`, `approvedAt`, `approvalNote`. |
| `GET /api/reports/sales` & `/export` | Mỗi dòng trả thêm **`refundedCount`**, **`refundedTotal`**, **`inventoryLoss`**, **`netProfitEstimate`** (khi `groupBy=shift` thì `inventoryLoss` và `netProfitEstimate` là `null`). |
| `GET /api/reports/top-products` | Mỗi dòng trả thêm **`grossRevenue`** (trước giảm giá) và **`netRevenue`** (sau phân bổ giảm giá). Vẫn giữ field `revenue` (= `netRevenue`) để tương thích ngược. |
| `GET /api/reports/inventory-valuation` | Thêm query `?includeInactive=false\|true` (mặc định `false` — chỉ tính sản phẩm đang bán `is_active = true`). |
| `POST /api/shifts/close` | Chặn `409` nếu ca vẫn còn đơn ở trạng thái `PENDING_PAYMENT` (chờ thanh toán VietQR). |

---

## Phần 3. Các đầu API MỚI HOÀN TOÀN

### 3.1. Đóng ca hộ nhân viên (`Shifts`)
- **`POST /api/shifts/:id/force-close`** — Quyền: `MANAGER`, `ADMIN`
  - **Body:** `{ "actualCash": 1500000, "note": "Nhân viên nghỉ đột xuất, quản lý kiểm két" }` (`note` bắt buộc `3–500` ký tự)
  - **Response `200`:** `{ "shiftId": 12, "expected": 1500000, "actual": 1500000, "variance": 0, "status": "CLOSED" | "PENDING_APPROVAL", "closedBy": 2 }`

### 3.2. Thanh toán VietQR (`Payments`)
Luồng chuẩn cho FE: Tạo đơn chờ (`PENDING_PAYMENT`) + hiện `qrUrl` → Poll trạng thái mỗi 2–3s → Hoàn tất (`COMPLETED`) hoặc Hủy (`CANCELLED`).

1. **`POST /api/payments/vietqr`** — Quyền: `CASHIER`, `MANAGER` *(hỗ trợ header `Idempotency-Key`)*
   - **Body:** Giống `POST /api/pos/checkout`, nhưng `payments` phải có **đúng 1 khoản `method: "BANK"`** với số tiền là số nguyên dương VND.
   - **Response `201`:** `{ orderId, orderCode, status: "PENDING_PAYMENT", total, bankAmount, paymentCode, expiresAt, qrUrl, bankInfo: { bankId, accountNo, accountName, template } }`
2. **`GET /api/payments/vietqr/:orderId/status`** — Quyền: `CASHIER` *(đơn mình)*, `MANAGER`, `ADMIN`
   - **Response `200`:** `{ orderId, orderCode, status, paymentStatus, total, bankAmount, paymentCode, qrUrl, expiresAt, paidAt, providerTxId, isExpired }`
3. **`POST /api/payments/vietqr/:orderId/cancel`** — Quyền: `CASHIER` *(đơn mình)*, `MANAGER`, `ADMIN`
   - **Body:** `{ "note": "..." }` *(tùy chọn)* — Hủy đơn chờ & hoàn trả tồn kho ngay lập tức.
4. **`POST /api/payments/vietqr/:orderId/confirm`** — Quyền: `MANAGER`, `ADMIN`
   - **Body:** `{ "referenceCode": "..." }` *(tùy chọn)* — Xác nhận thủ công đã nhận tiền chuyển khoản khi webhook chậm.
5. **`POST /api/payments/vietqr/webhook`** — Dành riêng cho SePay (`Authorization: Apikey <VIETQR_WEBHOOK_SECRET>`), FE không gọi.

### 3.3. Quản lý Vai trò (`Roles`)
1. **`GET /api/roles`** — Quyền: `ADMIN`, `MANAGER` → Trả mảng `[{ id, name, description, createdAt, userCount }]`.
2. **`GET /api/roles/:id`** — Quyền: `ADMIN`, `MANAGER` → Chi tiết 1 vai trò.
3. **`POST /api/roles`** — Quyền: `ADMIN` → Body `{ name (UPPER_SNAKE_CASE), description? }`.
4. **`PATCH /api/roles/:id`** — Quyền: `ADMIN` → Body `{ name?, description? }` *(không cho đổi tên 3 role hệ thống `ADMIN`, `MANAGER`, `CASHIER`)*.
5. **`DELETE /api/roles/:id`** — Quyền: `ADMIN` → Trả `204` *(không cho xóa 3 role hệ thống hoặc role đang có user)*.

---

## Phần 4. Danh mục Toàn bộ 47 Đầu API Hiện hành

| Nhóm | Method | Endpoint | Quyền | Trạng thái so với bản cũ |
|---|---|---|---|---|
| **System** | `GET` | `/health` | Công khai | Giữ nguyên |
| **Auth** | `POST` | `/api/auth/login` | Công khai | Mở rộng *(thêm `username`, `fullName`)* |
| | `POST` | `/api/auth/refresh` | Công khai | Giữ nguyên |
| | `POST` | `/api/auth/logout` | Công khai | Giữ nguyên |
| | `POST` | `/api/auth/logout-all` | Đã đăng nhập | Mở rộng *(thu hồi accessToken ngay)* |
| | `GET` | `/api/auth/me` | Đã đăng nhập | Giữ nguyên |
| | `POST` | `/api/auth/change-password` | Đã đăng nhập | **Breaking** *(trả `200` + token mới)* |
| **Users** | `GET` | `/api/users` | `ADMIN`, `MANAGER` | Mở rộng *(thêm `MANAGER`)* |
| | `POST` | `/api/users` | `ADMIN` | Giữ nguyên |
| | `PATCH` | `/api/users/:id` | `ADMIN` | Mở rộng *(thu hồi token ngay khi khóa/đổi role)* |
| | `PATCH` | `/api/users/:id/reset-password` | `ADMIN` | Mở rộng *(thu hồi token ngay)* |
| **Roles** | `GET` | `/api/roles` | `ADMIN`, `MANAGER` | **Mới** |
| | `GET` | `/api/roles/:id` | `ADMIN`, `MANAGER` | **Mới** |
| | `POST` | `/api/roles` | `ADMIN` | **Mới** |
| | `PATCH` | `/api/roles/:id` | `ADMIN` | **Mới** |
| | `DELETE` | `/api/roles/:id` | `ADMIN` | **Mới** |
| **Products** | `GET` | `/api/products` | Đã đăng nhập | **Breaking** *(đổi sang `{ rows, page, pageSize, hasMore }` + `search`)* |
| | `POST` | `/api/products` | `ADMIN`, `MANAGER` | **Breaking** *(bắt buộc unit `conversion_rate = 1`)* |
| | `GET` | `/api/products/barcode/:barcode` | Đã đăng nhập | Giữ nguyên |
| | `PATCH` | `/api/products/:productId` | `ADMIN`, `MANAGER` | Giữ nguyên |
| | `POST` | `/api/products/:productId/units` | `ADMIN`, `MANAGER` | Giữ nguyên |
| | `PATCH` | `/api/products/:productId/units/:unitId` | `ADMIN`, `MANAGER` | Giữ nguyên |
| **Inventory** | `POST` | `/api/inventory/import` | `ADMIN`, `MANAGER` | **Breaking** *(chặn `expDate <= todayVn` & trùng `batchCode`)* |
| | `GET` | `/api/inventory/batches` | `ADMIN`, `MANAGER` | Giữ nguyên *(chuẩn ngày VN)* |
| | `GET` | `/api/inventory/low-stock` | `ADMIN`, `MANAGER` | Giữ nguyên *(chuẩn ngày VN)* |
| | `POST` | `/api/inventory/adjust` | `ADMIN`, `MANAGER` | **Breaking** *(bắt buộc `note >= 3` & chặn cộng lô `EXPIRED`)* |
| | `GET` | `/api/inventory/movements` | `ADMIN`, `MANAGER` | Giữ nguyên *(có thêm `unitCost` cho `IMPORT`)* |
| **POS** | `POST` | `/api/pos/checkout` | `CASHIER`, `MANAGER` | **Breaking** *(bỏ `MIXED`, `amount > 0`, kiểm soát giảm giá)* |
| **Payments** | `POST` | `/api/payments/vietqr` | `CASHIER`, `MANAGER` | **Mới** |
| | `GET` | `/api/payments/vietqr/:orderId/status` | `CASHIER`*, `MANAGER`, `ADMIN` | **Mới** |
| | `POST` | `/api/payments/vietqr/:orderId/cancel` | `CASHIER`*, `MANAGER`, `ADMIN` | **Mới** |
| | `POST` | `/api/payments/vietqr/:orderId/confirm` | `MANAGER`, `ADMIN` | **Mới** |
| | `POST` | `/api/payments/vietqr/webhook` | SePay Apikey | **Mới** |
| **Orders** | `GET` | `/api/orders` | `CASHIER`*, `MANAGER`, `ADMIN` | Mở rộng *(thêm filter `shiftId`, `status` & field hoàn trả)* |
| | `GET` | `/api/orders/:id` | `CASHIER`*, `MANAGER`, `ADMIN` | Mở rộng *(thêm field giảm giá & hoàn trả)* |
| | `POST` | `/api/orders/:id/return` | `MANAGER`, `ADMIN` | **Breaking** *(bắt buộc `note`, `refundMethod`, `refundShiftId`)* |
| **Shifts** | `GET` | `/api/shifts/current` | `CASHIER`, `MANAGER` | **Breaking** *(bỏ quyền `ADMIN`)* |
| | `GET` | `/api/shifts/history` | `CASHIER`*, `MANAGER`, `ADMIN` | Mở rộng *(thêm `closedBy`, `approvedBy`, `approvedAt`, `approvalNote`)* |
| | `POST` | `/api/shifts/open` | `CASHIER`, `MANAGER` | **Breaking** *(bỏ quyền `ADMIN`)* |
| | `POST` | `/api/shifts/close` | `CASHIER`, `MANAGER` | **Breaking** *(bỏ quyền `ADMIN`, chặn nếu còn đơn `PENDING_PAYMENT`)* |
| | `POST` | `/api/shifts/:id/force-close` | `MANAGER`, `ADMIN` | **Mới** |
| | `GET` | `/api/shifts/pending` | `MANAGER`, `ADMIN` | Giữ nguyên |
| | `POST` | `/api/shifts/approve` | `MANAGER`, `ADMIN` | **Breaking** *(chặn tự duyệt `403`, thêm `note?`)* |
| **Reports** | `GET` | `/api/reports/sales` | `ADMIN`, `MANAGER` | Mở rộng *(thêm hoàn trả, thất thoát kho, lãi ròng)* |
| | `GET` | `/api/reports/sales/export` | `ADMIN`, `MANAGER` | Mở rộng *(thêm 4 cột tương ứng)* |
| | `GET` | `/api/reports/top-products` | `ADMIN`, `MANAGER` | Mở rộng *(thêm `grossRevenue`, `netRevenue`)* |
| | `GET` | `/api/reports/inventory-valuation` | `ADMIN`, `MANAGER` | Mở rộng *(thêm `?includeInactive=false\|true`)* |

*\*Ghi chú: `CASHIER` chỉ xem/hủy được đơn hàng và lịch sử ca của chính tài khoản mình.*

---

## Checklist nhanh để FE kiểm tra & fix lỗi không đổ dữ liệu

1. **Màn hình Danh sách sản phẩm / POS:** Kiểm tra chỗ parse `GET /api/products` — đổi từ `res.data` (array) → **`res.data.rows`**.
2. **Màn hình Thanh toán POS:** Bỏ tùy chọn `method: 'MIXED'`, gửi 2 dòng `CASH` + `BANK`; khi giảm giá phải gửi kèm `discountReason` và ẩn/khóa ô giảm giá cho `CASHIER`.
3. **Màn hình Đổi mật khẩu:** Lưu lại `accessToken` + `refreshToken` từ response `200` của `POST /api/auth/change-password`.
4. **Màn hình Hoàn trả hóa đơn:** Bổ sung chọn `refundMethod` (`CASH` / `BANK`), gửi `refundShiftId` (ca đang mở) khi chọn `CASH`, và bắt buộc nhập `note >= 3` ký tự.
5. **Màn hình Điều chỉnh kho:** Bắt buộc nhập `note >= 3` ký tự khi gọi `POST /api/inventory/adjust`.
6. **Luồng `ADMIN`:** Không gọi `/api/shifts/current`, `/open`, `/close` trên màn hình Giám đốc (sẽ dính `403`).
