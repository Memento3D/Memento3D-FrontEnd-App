# Memento3D App

Ứng dụng Flutter cho khách hàng Memento3D: chụp ảnh hoặc quay video vật thể, tải lên, theo dõi quá trình dựng 3D, xem mô hình, tùy chỉnh, đặt in và theo dõi đơn hàng. Giao diện có tiếng Việt và tiếng Anh.

Tài liệu chung của dự án (kiến trúc, nghiệp vụ, API, bảo mật, triển khai) nằm ở repo [Memento3D-Doc](https://github.com/Memento3D/Memento3D-Doc), thư mục `tai-lieu/`. README này chỉ ghi phần riêng của app.

## Công nghệ

Flutter, Dart 3.13 trở lên. Thư viện chính: `camera`, `image_picker`, `video_player`, `file_picker`, `sensors_plus` (hỗ trợ góc chụp), `http`, `shared_preferences`, `webview_flutter` (trình xem mô hình 3D), `qr_flutter`, `google_fonts`, `animations`, `flutter_localizations`.

## Cấu trúc

```text
lib/
├── main.dart                 Điểm chạy chính
├── app/                      Luồng chụp ảnh
├── core/
│   ├── network/api_config.dart   Địa chỉ backend và endpoint
│   ├── constants/, theme/, utils/, widgets/
├── features/<miền>/{data,domain,presentation}
│   auth, home (cửa hàng), scans, uploads, reconstruction,
│   model_viewer, customization, orders
├── screens/                  Màn hình chụp, xem lại, xử lý, báo cáo in được
├── l10n/                     Chuỗi tiếng Việt/tiếng Anh (app_vi.arb, app_en.arb)
├── main_*_preview.dart, preview_*_main.dart, ...   Điểm chạy riêng để xem nhanh từng màn hình
test/                         Widget test, test gọi API, test hợp đồng với backend
tool/                         Trình xem mô hình (model_viewer), script kiểm API thật, plugin Figma
```

## Chạy ở máy dev

```powershell
flutter pub get
flutter run --dart-define=API_URL=http://<IP máy chạy backend>:8080
```

- `API_URL` mặc định là backend production trên Render (`https://memento3d-backend.onrender.com`). Khi dev luôn truyền địa chỉ backend local.
- Máy ảo Android: `http://10.0.2.2:8080`. Điện thoại thật: IP LAN của máy tính.
- Bản web của app: `flutter build web --dart-define=API_URL=http://localhost:8080`; cổng phục vụ bản web phải có trong `CORS_ALLOWED_ORIGINS` của backend. Lệnh build có thể sửa `pubspec.lock` và file localization sinh tự động, kiểm tra `git status` trước khi commit.
- Trên Windows cần bật Developer Mode để build có plugin.

Xem một màn hình riêng lẻ, ví dụ trình xem mô hình:

```powershell
flutter run -t lib/main_model_viewer_preview.dart --dart-define=VIEWER_MODEL_URL=<url GLB>
```

## Kiểm thử

```powershell
flutter analyze
flutter test
flutter test test/order_flow_api_test.dart   # một file
```

Khoảng 67 file test. `backend_contract_regression_test.dart` khóa định dạng dữ liệu trao đổi với backend; khi backend đổi API, sửa test này cùng lúc.

## Hành vi cần biết

- Sản phẩm có `requiresPersonalModel = true` không có nút thêm vào giỏ; cửa hàng giải thích sản phẩm được in từ mô hình 3D của chính khách và dẫn sang luồng tạo mô hình.
- Đơn custom gửi `idempotencyKey` dạng `custom:<chuỗi hex ngẫu nhiên>` và giữ nguyên key khi thử lại.
- Token lưu bằng `shared_preferences` (chưa mã hóa). Hướng cải thiện: `flutter_secure_storage`.

## Build phát hành

```powershell
flutter build apk --dart-define=API_URL=https://api.<domain>
flutter build appbundle --dart-define=API_URL=https://api.<domain>
```

Đổi domain backend phải build lại app.

## Tài liệu khác trong repo

| File | Nội dung | Ghi chú |
|------|----------|---------|
| [docs/WEB-APP-CUSTOMIZATION-PARITY-VI.md](docs/WEB-APP-CUSTOMIZATION-PARITY-VI.md) | Đồng bộ luồng mô hình và tùy chỉnh giữa web và app | 06/11/2026 |
| [docs/upload_progress_phase1.md](docs/upload_progress_phase1.md) | Màn hình tiến độ upload | 15/10/2026 |
| [docs/stitch-order-flow-prompts.md](docs/stitch-order-flow-prompts.md) | Prompt dựng lại giao diện luồng đặt hàng | 15/10/2026 |
| [API_AUDIT.md](API_AUDIT.md) | Đối chiếu API của app với backend | 18/10/2026, có thể đã cũ |
| [FRONTEND_ARCHITECTURE.md](FRONTEND_ARCHITECTURE.md) | Bản thiết kế kiến trúc và UI/UX ban đầu | 22/09/2026, là định hướng, không phải mô tả code hiện tại |
