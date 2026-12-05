import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

class AppConstants {
  static bool _isPhysicalAndroid = false;

  /// Gọi hàm này 1 lần trong main() trước runApp()
  static Future<void> init() async {
    if (!kIsWeb && Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      _isPhysicalAndroid = androidInfo.isPhysicalDevice;
    }
  }

  static String get baseUrl {
    if (kIsWeb) {
      // Khi chạy trên Trình duyệt Web (Chrome / Edge)
      return 'http://localhost:5000/api';
    } else if (Platform.isAndroid) {
      if (_isPhysicalAndroid) {
        // Khi chạy trên Điện thoại Android thật (kết hợp adb reverse tcp:5000 tcp:5000)
        return 'http://172.16.0.193:5000/api';
      }
      // Khi chạy trên Máy ảo Android Emulator
      return 'http://10.0.2.2:5000/api';
    } else {
      // Các trường hợp còn lại (Windows app / iOS / macOS)
      return 'http://localhost:5000/api';
    }
  }
}