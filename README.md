# Memento3D — Flutter Mobile Application

[![Flutter](https://img.shields.io/badge/Flutter-3.19%2B-02569B.svg)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.x-blue.svg)](https://dart.dev/)
[![Platform](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS-green.svg)](https://flutter.dev/)
[![Camera](https://img.shields.io/badge/Camera%20%26%20Sensors-Integrated-orange.svg)](https://pub.dev/packages/camera)
[![Localization](https://img.shields.io/badge/Localization-Vietnamese%20%26%20English-purple.svg)](https://flutter.dev/docs/development/accessibility-and-localization/internationalization)

> **Memento3D Mobile App** là ứng dụng di động thông minh dành cho khách hàng cá nhân (iOS & Android), biến chiếc điện thoại thông minh thành một trạm quét 3D chuyên nghiệp thông qua **Guided 360° Capture Wizard**, cảm biến con quay hồi chuyển (gyroscope) và kết nối điện toán đám mây Photogrammetry.

---

## 📱 1. Tổng Quan Ứng Dụng (Overview)

Ứng dụng Memento3D Mobile mang đến trải nghiệm quét 3D trực quan, liền mạch từ thế giới vật lý sang mô hình kỹ thuật số:
- **Hướng dẫn Chụp Quét 360° (Guided Capture Wizard):** Sử dụng camera và cảm biến góc nghiêng `sensors_plus` để hướng dẫn người dùng di chuyển vòng quanh vật thể theo từng độ cao (tầng thấp, tầng trung, tầng cao) với góc chụp tối ưu.
- **Kiểm tra sơ bộ tại thiết bị:** Cảnh báo rung tay, thiếu sáng và góc chụp không đủ độ chồng lấp trước khi gửi lên máy chủ.
- **Tải lên phân mảnh (Chunked Upload):** Đảm bảo truyền tải an toàn các gói ảnh nặng (30 - 100 ảnh) hoặc video 4K ngay cả khi mạng di động 4G/5G chập chờn.
- **Theo dõi tiến trình AI thời gian thực:** Quan sát trạng thái xử lý SfM, MVS và Meshing của cụm GPU đám mây.
- **Khám phá & Đặt hàng In 3D:** Duyệt các bộ sưu tập kỷ niệm độc bản (Little Moments, Keepsakes), cấu hình vật liệu in và theo dõi đơn hàng.

---

## 🚀 2. Kiến Trúc Ứng Dụng & Cấu Trúc Mã Nguồn

Ứng dụng áp dụng kiến trúc **Feature-First Clean Architecture**:

```text
Memento3D-FrontEnd-App/
├── pubspec.yaml                        # Quản lý packages, assets và cấu hình Flutter
├── l10n.yaml                           # Cấu hình đa ngôn ngữ (Localization)
├── lib/
│   ├── main.dart                       # Entry point ứng dụng, khởi tạo Theme & Routes
│   ├── core/                           # Tiện ích dùng chung
│   │   ├── constants/                  # Bảng màu sắc (AppColors - Deep Dark Theme)
│   │   ├── network/                    # ApiClient, ApiConfig, ErrorMapper
│   │   ├── theme/                      # AppTheme (Dark Mode Deep Slate & Material 3)
│   │   └── utils/                      # Helper định dạng, kiểm tra hợp lệ
│   ├── features/                       # Chia theo module tính năng (Feature-Driven)
│   │   ├── auth/                       # Đăng nhập, Đăng ký, Google Sign-In, Token Storage
│   │   │   ├── data/                   # UserModel, AuthService, AuthStorage (SharedPreferences)
│   │   │   └── presentation/           # LoginScreen, RegisterScreen, GoogleSignInButton
│   │   ├── home/                       # Trang chủ, Banner, Danh mục khoảnh khắc
│   │   │   ├── presentation/           # MainScreen, HomeTabView, MomentsCategory, HeroCards
│   │   └── scans/                      # Quản lý phiên quét và danh sách mô hình
│   │       ├── data/                   # ScanModel, ScanRepository, ScanService
│   │       └── presentation/           # DashboardScreen, ScanWizard, CreateScanModal, ScanCard
│   ├── screens/                        # Màn hình chuyên dụng cho Camera & Sensor
│   │   ├── camera_screen.dart          # Giao diện camera trực tiếp
│   │   ├── camera_view.dart            # Live camera preview với grid overlay
│   │   ├── capture_wizard.dart         # Wizard hướng dẫn di chuyển 360 độ quanh vật thể
│   │   ├── capture_review_screen.dart  # Xem lại bộ ảnh trước khi tải lên
│   │   └── processing_screen.dart      # Màn hình theo dõi tiến trình dựng 3D
│   └── l10n/                           # Tài nguyên đa ngôn ngữ (i18n)
│       ├── app_en.arb                  # Bản địa hóa Tiếng Anh
│       ├── app_vi.arb                  # Bản địa hóa Tiếng Việt
│       └── app_localizations.dart      # Code sinh tự động của Flutter Intl
```

---

## 🛠️ 3. Thư Viện Cốt Lõi & Dependencies

| Gói Thư Viện (Package) | Phiên Bản | Mục Đích Sử Dụng |
|---|---|---|
| `camera` | `^0.12.1` | Điều khiển phần cứng máy ảnh điện thoại, khóa nét và chụp liên tục |
| `sensors_plus` | `6.1.2` | Đọc dữ liệu con quay hồi chuyển và gia tốc kế để định vị góc chụp của người dùng |
| `google_fonts` | `^6.2.1` | Phông chữ chuẩn quốc tế hiện đại (Plus Jakarta Sans) |
| `http` | `^1.2.0` | Client gọi REST API tới máy chủ Memento3D Backend |
| `shared_preferences` | `^2.2.0` | Lưu trữ Access Token, Refresh Token và thông tin phiên người dùng an toàn |
| `flutter_localizations` | `SDK` | Hỗ trợ đa ngôn ngữ Tiếng Việt và Tiếng Anh |

---

## 🎨 4. Phong Cách Thiết Kế (UI/UX Design)

- **Deep Dark Palette:** Nền tối sang trọng `#080c14` kết hợp các điểm nhấn phát sáng Cyan `#0ea5e9` và Purple `#a855f7` tương thích hoàn hảo với phong cách Cyber Forge của Web Client.
- **Haptic & Visual Feedback:** Phản hồi xúc giác rung nhẹ khi đạt góc chụp chuẩn và hiển thị vòng cung tròn định hướng 360° trên màn hình camera.
- **Bản địa hóa 100%:** Hỗ trợ song ngữ chuẩn xác (Tiếng Việt và Tiếng Anh).

---

## 🚦 5. Hướng Dẫn Cài Đặt & Khởi Chạy

### Yêu Cầu Môi Trường:
- **Flutter SDK:** Phiên bản `3.19.0` trở lên (Dart 3.x).
- **Thiết bị chạy:**
  - Android Studio / Android SDK (API level 24+) hoặc thiết bị thật kết nối USB Debugging.
  - Xcode (dành cho macOS kiểm thử iOS).

### 1. Tải Dependencies & Sinh File Bản Địa Hóa
```bash
cd Memento3D-FrontEnd-App

# Tải các gói thư viện
flutter pub get

# Sinh mã nguồn đa ngôn ngữ
flutter gen-l10n
```

### 2. Cấu Hình Địa Chỉ Máy Chủ Backend
Cấu hình địa chỉ IP máy tính chạy Backend trong `lib/core/network/api_config.dart`:
```dart
class ApiConfig {
  // Đối với Android Emulator: 10.0.2.2 trỏ về localhost của máy chủ
  static const String baseUrl = 'http://10.0.2.2:8080/api/v1';
  
  // Đối với thiết bị thật kết nối cùng mạng WiFi:
  // static const String baseUrl = 'http://192.168.1.xxx:8080/api/v1';
}
```

### 3. Khởi Chạy Ứng Dụng
```bash
# Xem danh sách thiết bị đang kết nối
flutter devices

# Khởi chạy trên thiết bị đã chọn
flutter run
```

### 4. Đóng Gói Ứng Dụng (Build Release)
```bash
# Đóng gói APK Android
flutter build apk --release

# Đóng gói Android App Bundle (AAB) cho Google Play
flutter build appbundle --release
```

---

## 🧪 6. Kiểm Thử (Testing)

```bash
# Chạy toàn bộ Unit Tests của Flutter
flutter test

# Kiểm tra phân tích tĩnh (Static Analysis)
flutter analyze
```

---

## 👥 7. Đội Ngũ Phát Triển & Bản Quyền
- **Technical Lead & Mobile Architect:** Lê Tuấn Kiệt ([KietLT33](https://github.com/KietLT33))
- Dự án được bảo vệ bản quyền bởi **Memento3D Engineering Team**.