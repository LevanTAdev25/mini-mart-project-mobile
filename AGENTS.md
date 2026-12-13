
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

## 8. Flutter Verification

Sau khi chỉnh sửa code, thực hiện:

1. dart format trên các file đã chỉnh sửa.
2. flutter analyze.
3. flutter test (nếu có test phù hợp).
4. git diff --check.

Nếu phát hiện lỗi mới do thay đổi vừa thực hiện,
phải xử lý trước khi báo cáo hoàn thành.
