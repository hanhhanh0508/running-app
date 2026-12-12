# Running Tracker App (Flutter)

Ứng dụng di động theo dõi chạy bộ GPS thời gian thực (**Running Tracker**), phát triển bằng **Flutter** kết nối với Backend RESTful API (**Node.js + Express + PostgreSQL** tại repo [`running-api`](https://github.com/hanhhanh0508/running-api)).

## Tính năng chính

1. **Xác thực người dùng (JWT Authentication)**
   - Đăng ký tài khoản mới và đăng nhập bảo mật bằng JWT Token.
   - Tự động lưu và khôi phục phiên đăng nhập qua `SharedPreferences`.
2. **Theo dõi chạy bộ GPS thời gian thực (`TrackingScreen`)**
   - Xin quyền truy cập vị trí trên Android / iOS / Web, định vị và vẽ trực tiếp đường chạy (`Polyline`) trên bản đồ `flutter_map` (Geoapify).
   - Bộ lọc nhiễu bước nhảy GPS (`1m <= step < 100m`), bấm giờ trực tiếp, tính quãng đường (km), Pace (phút/km) và lượng Calo tiêu thụ dựa trên cân nặng người dùng.
   - Hỗ trợ đầy đủ các trạng thái: **Bắt đầu chạy**, **Tạm dừng**, **Tiếp tục**, **Kết thúc & Lưu**, hoặc **Hủy buổi chạy nháp**.
   - Đồng bộ từng tọa độ GPS theo thời gian thực lên bảng `run_coordinates`.
3. **Lịch sử & Chi tiết lộ trình (`HistoryScreen` & `RunDetailScreen`)**
   - Danh sách các buổi chạy đã hoàn thành, hỗ trợ kéo để làm mới (`RefreshIndicator`) và tự đồng bộ khi chuyển tab.
   - Xem lại bản đồ lộ trình chi tiết (điểm xuất phát, điểm kết thúc, quãng đường, thời gian, pace trung bình, calo) và xóa buổi chạy.
4. **Thống kê & Mục tiêu tuần (`StatsScreen`)**
   - Tổng quan kết quả chạy bộ 7 ngày gần nhất (Tổng quãng đường, Số buổi chạy, Tổng Calo, Pace trung bình).
   - Thanh tiến độ hoàn thành **Mục tiêu tuần (km)** và biểu đồ cột trực quan bằng `fl_chart`.
5. **Hồ sơ cá nhân (`ProfileScreen`)**
   - Xem và cập nhật Họ tên, Cân nặng (kg), Chiều cao (cm) và Mục tiêu tuần (km).
   - Tự động tính toán và phân loại **chỉ số BMI** từ cân nặng & chiều cao, dùng cân nặng thực tế để tính Calo khi chạy bộ.
6. **Huấn luyện viên Chạy bộ AI (`AiCoachScreen` & Đánh giá buổi chạy)**
   - Xử lý ngôn ngữ tự nhiên tiếng Việt theo kiến trúc kiểu Rasa (phân loại **Intent** bằng TF-IDF Cosine + trích xuất **Entity** `km`, `phút`, `calo` chạy 100% cục bộ không phụ thuộc API Key ngoài).
   - Kết nối trực tiếp dữ liệu PostgreSQL cá nhân để tư vấn tiến độ tuần, gợi ý cự ly hôm nay, phân tích BMI, tính năng lượng tiêu hao, lên giáo án tuần và đánh giá chuyên sâu từng buổi chạy trong `RunDetailScreen`.

## Công nghệ & Thư viện chính

- **Framework:** Flutter (Material Design)
- **Bản đồ & Định vị GPS:** `flutter_map`, `latlong2`, `geolocator`
- **Biểu đồ thống kê:** `fl_chart`
- **Kết nối API & Lưu trữ cục bộ:** `http`, `shared_preferences`, `device_info_plus`

## Cấu trúc thư mục `lib/`

```text
lib/
├── config/
│   └── constants.dart          # Cấu hình tự động Base URL theo thiết bị & Map Tile URL
├── screens/
│   ├── login_screen.dart       # Màn hình đăng nhập
│   ├── register_screen.dart    # Màn hình đăng ký
│   ├── home_screen.dart        # Khung điều hướng BottomNavigationBar 4 tab
│   ├── tracking_screen.dart    # Màn hình bản đồ theo dõi chạy bộ GPS
│   ├── history_screen.dart     # Danh sách lịch sử các buổi chạy
│   ├── run_detail_screen.dart  # Xem lại lộ trình bản đồ & thông số buổi chạy
│   ├── stats_screen.dart       # Thống kê 7 ngày, biểu đồ cột & mục tiêu tuần
│   ├── profile_screen.dart     # Hồ sơ cá nhân, chỉ số BMI, chỉnh sửa & đăng xuất
│   └── ai_coach_screen.dart    # Trợ lý AI Running Coach (NLU tiếng Việt + gợi ý cá nhân hóa)
├── services/
│   └── api_service.dart        # Lớp gọi REST API kèm JWT Header
└── main.dart                   # Điểm khởi chạy ứng dụng
```

## Hướng dẫn cài đặt & chạy ứng dụng

### 1. Khởi chạy Backend trước
Đảm bảo server [`running-api`](https://github.com/hanhhanh0508/running-api) đang chạy ở cổng `5000` (`http://localhost:5000`).

### 2. Cài đặt gói thư viện Flutter
```bash
flutter pub get
```

### 3. Chạy ứng dụng
`AppConstants` trong `lib/config/constants.dart` tự động nhận diện môi trường chạy:
- **Máy ảo Android Emulator:** tự dùng `http://10.0.2.2:5000/api`
- **Web / Windows / macOS / iOS Simulator:** tự dùng `http://localhost:5000/api`
- **Điện thoại Android thật:**
  - *Cách 1 (Wi-Fi / Mobile Hotspot):* Kết nối cùng mạng với máy tính và đặt IP máy tính trong `physicalAndroidBaseUrl` (hoặc truyền `--dart-define`):
    ```bash
    flutter run --dart-define=API_BASE_URL=http://<IP_MAY_TINH>:5000/api
    ```
  - *Cách 2 (Cắm cáp USB với `adb reverse`):*
    ```bash
    adb reverse tcp:5000 tcp:5000
    flutter run --dart-define=API_BASE_URL=http://localhost:5000/api
    ```
