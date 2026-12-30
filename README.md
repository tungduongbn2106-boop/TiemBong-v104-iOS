# Tiệm Bông — Ứng dụng iOS 26 (SwiftUI)

Bản iOS gốc được viết bằng **SwiftUI** tương thích hoàn toàn với **iOS 26**, giữ nguyên toàn bộ giao diện boutique màu be/kem, đơn vị tiền tệ **KRW (`₩`)**, phần **Cập nhật trạng thái 3 bước sang trọng** (`Nhận tiền 50% / 100%` → `Đã bó hoa xong` → `Đã gửi hoa`) và **tiếng chuông thông báo (`bell_chime.wav`)**.

## Cách 1: Tự động tạo file `.ipa` miễn phí bằng GitHub Actions (Không cần máy Mac)

1. Tạo một repository mới trên GitHub (có thể để Private).
2. Tải toàn bộ thư mục `TiemBong-iOS26` này lên repository đó (đảm bảo có thư mục `.github/workflows/build-ios.yml` và `project.yml`).
3. Vào tab **Actions** trên GitHub → chọn **Build TiemBong iOS 26 IPA** → nhấn **Run workflow**.
4. Chờ khoảng 2–3 phút, tải file **`TiemBong-v1.0.1-iOS26.ipa`** trong mục **Artifacts**.
5. Cài file `.ipa` lên iPhone iOS 26 bằng **Sideloadly** (chạy trực tiếp trên Windows!), **AltStore**, hoặc **SideStore** bằng Apple ID của bạn.

## Cách 2: Mở và cài trực tiếp bằng máy Mac + Xcode

```bash
brew install xcodegen
xcodegen generate
open TiemBong.xcodeproj
```

Chọn Team Apple ID của bạn trong **Signing & Capabilities**, cắm iPhone iOS 26 và nhấn **Run (⌘R)**.
