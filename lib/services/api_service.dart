
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/constants.dart';

class ApiService {
  static Future<Map<String, dynamic>> get(String endpoint) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');

    if (token == null || token.isEmpty) {
      throw Exception('Bạn chưa đăng nhập. Vui lòng đăng nhập lại.');
    }

    final response = await http.get(
      Uri.parse('${AppConstants.baseUrl}$endpoint'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;
    if (response.body.isNotEmpty) {
      try {
        data = jsonDecode(response.body);
      } catch (_) {
        data = null;
      }
    }

    if (response.statusCode == 200) {
      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }
      throw Exception('Dữ liệu phản hồi từ máy chủ không hợp lệ.');
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw Exception('Phiên đăng nhập hết hạn. Vui lòng đăng nhập lại.');
    }

    final message = data is Map ? data['message']?.toString() : null;
    throw Exception(message ?? 'Không thể kết nối máy chủ (${response.statusCode}).');
  }

  static Future<Map<String, dynamic>> getProfile() {
    return get('/users/profile');
  }

  static Future<Map<String, dynamic>> getStats() {
    return get('/runs/stats');
  }
}
