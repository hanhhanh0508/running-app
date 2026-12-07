import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

class AppConstants {
  static bool _isPhysicalAndroid = false;

  /// Cho phép ghi đè URL Backend qua --dart-define=API_BASE_URL=http://...:5000/api
  static const String _overrideBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// IP máy tính chạy Backend khi test trên điện thoại Android thật (cùng Wi-Fi / Mobile Hotspot).
  /// Nếu dùng cáp USB kèm lệnh `adb reverse tcp:5000 tcp:5000`, có thể đổi thành 'http://localhost:5000/api'.
  static const String physicalAndroidBaseUrl = 'http://192.168.137.1:5000/api';

  /// Khóa API bản đồ Geoapify dùng chung cho màn Chạy bộ và Chi tiết lộ trình
  static const String geoapifyApiKey = String.fromEnvironment(
    'GEOAPIFY_API_KEY',
    defaultValue: '10072f18dbea4d749606600ca849d3e0',
  );

  static String get mapTileUrl =>
      'https://maps.geoapify.com/v1/tile/osm-bright/{z}/{x}/{y}.png?apiKey=$geoapifyApiKey';

  /// Gọi hàm này 1 lần trong main() trước runApp()
  static Future<void> init() async {
    if (!kIsWeb && Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      _isPhysicalAndroid = androidInfo.isPhysicalDevice;
    }
  }

  static String get baseUrl {
    if (_overrideBaseUrl.isNotEmpty) {
      return _overrideBaseUrl;
    }
    if (kIsWeb) {
      // Khi chạy trên Trình duyệt Web (Chrome / Edge)
      return 'http://localhost:5000/api';
    } else if (Platform.isAndroid) {
      if (_isPhysicalAndroid) {
        // Khi chạy trên Điện thoại Android thật qua Wi-Fi / Mobile Hotspot
        return physicalAndroidBaseUrl;
      }
      // Khi chạy trên Máy ảo Android Emulator
      return 'http://10.0.2.2:5000/api';
    } else {
      // Các trường hợp còn lại (Windows app / iOS / macOS)
      return 'http://localhost:5000/api';
    }
  }
}
