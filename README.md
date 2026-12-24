# FBAutoPro — Mã nguồn App Auto Facebook iOS (Build ra `.ipa` không cần máy Mac)

Dự án SwiftUI tích hợp sẵn trình duyệt `WKWebView`, hệ thống tự động hóa bằng JavaScript, quản lý đa tài khoản bằng Cookie và workflow **GitHub Actions** để tự động đóng gói ra file `.ipa`.

## Tính năng chính
1. **Nuôi nick tổng hợp:** Tự động cuộn Newsfeed mượt, tự bấm Thích (Like), tự bình luận xoay vòng nhiều mẫu với tỉ lệ tùy chỉnh.
2. **Auto Like & Auto Comment riêng biệt:** Chạy trực tiếp trên Newsfeed, Trang cá nhân hoặc Group đang mở.
3. **Auto Kết bạn & Xác nhận lời mời kết bạn:** Tự động gửi lời mời ở mục Gợi ý hoặc bấm Xác nhận hàng loạt.
4. **Auto Tham gia nhóm:** Nhập danh sách ID hoặc link Group để tự mở và gửi yêu cầu tham gia.
5. **Auto Lướt Reels / Video & Auto Chọc (Poke).**
6. **Quản lý Đa tài khoản & Cookie:** Lấy/Copy Cookie (`c_user`, `xs`, ...), đăng nhập nhanh bằng Cookie, lưu nhiều nick và chuyển đổi nhanh không cần nhập lại mật khẩu.
7. **Chống Checkpoint & Giữ sáng màn hình:** Tùy chỉnh khoảng thời gian nghỉ ngẫu nhiên (delay min–max), giới hạn số lượt chạy, giữ màn hình không tắt khi đang treo auto.
8. **Chạy JavaScript tùy chỉnh (Custom JS) & Nhật ký trực tiếp (Live Log).**

## Cách build ra file `.ipa` miễn phí (không cần Mac)
1. Giải nén file `.zip` này.
2. Tạo một Repository mới trên **GitHub** (có thể để Private hoặc Public).
3. Tải toàn bộ thư mục & file bên trong lên nhánh `main` (lưu ý giữ nguyên thư mục ẩn `.github/workflows/build-ipa.yml`).
4. Vào tab **Actions** trên GitHub -> chọn workflow **Build Unsigned IPA** -> bấm **Run workflow** (hoặc chờ nó tự chạy ngay khi bạn push code).
5. Chờ khoảng 2–4 phút để máy chủ macOS biên dịch xong, kéo xuống mục **Artifacts** và tải về **FBAutoPro-Unsigned-IPA** (bên trong chứa file `FBAutoPro.ipa`).

## Cách cài file `.ipa` lên iPhone
- **TrollStore:** Cài trực tiếp vĩnh viễn (nếu iOS hỗ trợ).
- **ESign / Feather / KSign:** Ký bằng chứng chỉ P12 rồi cài trực tiếp trên iPhone.
- **AltStore / SideStore:** Cài miễn phí bằng Apple ID (gia hạn mỗi 7 ngày).

> **Lưu ý:** Khi chạy auto trên iPhone thường, hãy mở app ở màn hình chính (không thoát ra nền quá 30 giây vì iOS sẽ tạm dừng WebView). Nên thử nghiệm trên tài khoản phụ trước và đặt delay 5–15 giây để tránh checkpoint.
