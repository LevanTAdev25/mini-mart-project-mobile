
# AGENTS.md

## 1. General Rules

- Luôn giao tiếp bằng tiếng Việt.
- Đọc và hiểu yêu cầu trước khi thực hiện.
- Tuân thủ kiến trúc hiện tại của dự án.
- Ưu tiên tái sử dụng code có sẵn.
- Không tự ý mở rộng phạm vi công việc.
- Không suy đoán nghiệp vụ khi thiếu thông tin.
- Mỗi hàm không quá 40 dòng
- Hạn chế dùng if-else, hãy dùng if-return
- Không hardcode ( VD: Text('abc')), nên khai báo các biến vào file riêng
tránh hardcode ( VD: Text(StringValue.abc))
- Tất cả các widget, class phải dùng base, nếu chưa có thì sẽ phải tạo thêm

## 2. Mandatory Workflow

Bắt buộc thực hiện theo đúng thứ tự sau.
Không được bỏ qua hoặc đảo thứ tự các bước.

### Step 1: Analysis

- Đọc cấu trúc thư mục dự án.
- Đọc các file liên quan đến yêu cầu.
- Kiểm tra logic và kiến trúc hiện tại.
- Xác định nguyên nhân nếu đang sửa bug.
- Xác định phạm vi ảnh hưởng.
- Chưa được chỉnh sửa code ở bước này.

### Step 2: Planning

- Đề xuất phương án thực hiện.
- Liệt kê các file cần tạo hoặc chỉnh sửa.
- Giải thích lý do thay đổi từng file.
- Chia công việc thành các task nhỏ.
- Xác định tiêu chí hoàn thành.
- Đánh giá rủi ro nếu có.

### Step 3: Approval

- Trình bày kế hoạch cho người dùng.
- Dừng lại và chờ người dùng xác nhận.
- Chỉ được chỉnh sửa code sau khi được duyệt.
- Nếu cần thay đổi kế hoạch, phải xin phép lại.

### Step 4: Implementation

- Thực hiện lần lượt từng task đã được duyệt.
- Không thực hiện nhiều thay đổi không liên quan.
- Giữ nguyên các chức năng đang hoạt động.
- Không tự ý refactor toàn bộ dự án.
- Kiểm tra kết quả sau mỗi task.
- Chỉ chuyển sang task tiếp theo khi task
  hiện tại đã đạt tiêu chí hoàn thành.

### Step 5: Verification

- Kiểm tra lỗi cú pháp.
- Chạy lint và static analysis.
- Chạy các test liên quan.
- Kiểm tra git diff.
- Kiểm tra ảnh hưởng đến chức năng cũ.
- Nếu có lỗi, sửa và kiểm tra lại.
- Không báo thành công nếu chưa kiểm chứng.
- Nếu không thể kiểm tra, nêu rõ lý do.

### Step 6: Final Report

Báo cáo kết quả theo cấu trúc:

1. Công việc đã hoàn thành.
2. Danh sách file đã tạo hoặc chỉnh sửa.
3. Giải thích các thay đổi chính.
4. Kết quả kiểm tra và test.
5. Các vấn đề còn tồn tại.
6. Các đề xuất tiếp theo (nếu có).

## 3. Security Rules

- Không truy cập file ngoài phạm vi dự án.
- Không chỉnh sửa hoặc xóa file hệ thống.
- Không tự ý xóa file hoặc thư mục.
- Không đọc nội dung bí mật trong file .env.
- Không in password, token hoặc API key.
- Không hardcode thông tin nhạy cảm.
- Không tự ý thay đổi quyền hệ thống.
- Không tự ý cài đặt package hoặc phần mềm.
- Không thực thi lệnh nguy hiểm.
- Không tự ý thay đổi database production.
- Phải xin phép trước các thao tác có rủi ro.

## 4. Git Rules

- Không tự ý git commit.
- Không tự ý git push.
- Không tự ý chuyển branch.
- Không sử dụng git reset --hard.
- Không sử dụng git clean -fd.
- Không ghi đè thay đổi của người dùng.
- Không đưa file .env lên Git.

## 5. Code Quality

- Tuân thủ Clean Code.
- Tuân thủ SOLID khi phù hợp.
- Đặt tên biến và hàm rõ ràng.
- Không duplicate code không cần thiết.
- Xử lý exception đầy đủ.
- Không tạo abstraction không cần thiết.
- Ưu tiên thay đổi nhỏ và dễ bảo trì.

## 6. Completion Rules

- Không bỏ qua bất kỳ bước bắt buộc nào.
- Không đánh dấu task hoàn thành khi còn lỗi.
- Không che giấu lỗi hoặc kết quả test thất bại.
- Nếu gặp vấn đề ngoài phạm vi, báo cáo
  cho người dùng thay vì tự ý chỉnh sửa.


## 7. Flutter Rules

- Tuân thủ kiến trúc hiện tại của dự án.
- Sử dụng Dart null safety.
- Sử dụng const constructor khi có thể.
- Không viết business logic trực tiếp trong UI.
- Không gọi API trực tiếp trong Widget.
- Tái sử dụng Dio instance từ Base API.
- Không tạo nhiều Dio instance không cần thiết.
- Sử dụng interceptor để xử lý request/response.
- Xử lý lỗi 4xx, 5xx tập trung tại Error Handler.
- Không hardcode URL, token hoặc API key.
- Quản lý loading, success và error rõ ràng.
- Tái sử dụng theme, widget và constants.
- Không tự ý thay đổi thư viện state management.

### Kiểu chữ dùng chung

Dùng `BaseTextStyles` trong `lib/const/base_text_styles.dart` hoặc kiểu tương ứng từ theme. Bảng này lấy phân cấp chữ của trang chủ làm chuẩn.

| Vai trò | Kiểu chữ | Cỡ và độ đậm |
|---|---|---|
| Tiêu đề màn hình | `screenTitle` | 18 / 600 |
| Tiêu đề mục | `sectionTitle` | 16 / 600 |
| Tiêu đề thẻ hoặc dòng | `itemTitle` | 14 / 600 |
| Nội dung | `body` | 14 / 400 |
| Nhãn nút và tab đang chọn | `button` | 13 / 600 |
| Tab chưa chọn | `tab` | 13 / 500 |
| Chú thích | `caption` | 12 / 400 |
| Số liệu nổi bật | `metric` | 26 / 700 |

Dùng Be Vietnam Pro qua theme. Các tiêu đề cùng cấp dùng chung màu `BaseColor.tetInk`. Chỉ ghi đè màu qua `copyWith` khi cần tương phản trên nền khác hoặc biểu thị trạng thái. Dùng `BaseFitText` cho nhãn một dòng trong vùng hẹp và cho nội dung dài xuống dòng theo bố cục.

### Bố cục theo kích thước màn hình

- Khi tạo hoặc sửa màn hình, dùng các thành phần trong `lib/base/responsive/` để bố cục thích ứng với chiều rộng khả dụng và cỡ chữ hệ thống.
- Dùng `BaseContent` cho vùng nội dung cần căn giữa, giới hạn chiều rộng và điều chỉnh lề ngang. Khi cần phân biệt điện thoại hẹp, dùng `BaseResponsive.isCompact(context)` để dùng chung ngưỡng của dự án.
- Dùng `BaseAdaptiveGrid` cho lưới cần giảm số cột và `BaseAdaptiveRow` cho các trường hoặc nút cần chuyển từ hàng ngang sang xếp dọc. Giữ kích thước nút, biểu tượng và vùng chạm theo chuẩn base khi bố cục thay đổi.
- Khi thay đổi bố cục, kiểm tra màn hình ở các kích thước 320×568, 360×740, 393×851 và 430×932 theo `test/responsive_cases.dart`, kể cả khi tăng cỡ chữ. Nội dung phải đọc được, các nút phải bấm được và bố cục không bị tràn.

### Loading skeleton dùng chung

- Mọi màn hình tạo mới hoặc cập nhật về sau khi tải dữ liệu (tải lần đầu và kéo làm mới / refresh) phải hiển thị loading skeleton bằng `BaseSkeleton` trong `lib/base/widget/base_skeleton.dart` (cùng `BaseSkeleton.block`), thống nhất hiệu ứng shimmer như màn trang chủ quản lý (`ManagerHomeView`, `ManagerRevenueChart`).
- Truyền `placeholder` bám sát bố cục thật của thẻ, danh sách hoặc biểu đồ và giữ kích thước qua `child` của `BaseSkeleton` để tránh giật giao diện khi dữ liệu tải xong.
- Không dùng spinner xoay toàn màn hình thay cho vùng nội dung dữ liệu và không tự viết hiệu ứng shimmer riêng lẻ; dùng màu mặc định của lớp base (`BaseColor.skeletonBase`, `BaseColor.skeletonHighlight`).

## 8. Flutter Verification

Sau khi chỉnh sửa code, thực hiện:

1. dart format trên các file đã chỉnh sửa.
2. flutter analyze.
3. flutter test (nếu có test phù hợp).
4. git diff --check.

Nếu phát hiện lỗi mới do thay đổi vừa thực hiện,
phải xử lý trước khi báo cáo hoàn thành.

## Quy tắc nút cho toàn ứng dụng

- Dùng `BaseButton` cho nút hành động, nút biểu tượng, tab và bộ chọn. Chọn loại nút theo chức năng.
- Màn hình chỉ cung cấp nội dung, kích thước, hành động và trạng thái. Màu nền, chữ, biểu tượng, viền, gradient và phản hồi khi tương tác do lớp base quản lý.
- Khi cần kiểu nút mới, bổ sung kiểu dùng chung trong `lib/base/button/`. Không ghi đè màu bằng widget con hoặc tạo nút Material trực tiếp trong màn hình.
- Hiệu ứng gradient (`LinearGradient`) chỉ dùng cho `BaseButton` (và `HeroHeader` trang chủ hiện có); các thẻ nội dung nổi bật dùng màu đỏ đô đồng nhất `BaseColor.tetBurgundy`.
