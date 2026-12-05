import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/constants.dart';

class ApiService {
  static Future<Map<String, String>> _authHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');

    if (token == null || token.isEmpty) {
      throw Exception('Bạn chưa đăng nhập. Vui lòng đăng nhập lại.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Map<String, dynamic> _parseResponse(http.Response response) {
    dynamic data;
    if (response.body.isNotEmpty) {
      try {
        data = jsonDecode(response.body);
      } catch (_) {
        data = null;
      }
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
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

  static Future<Map<String, dynamic>> get(String endpoint) async {
    final headers = await _authHeaders();
    final response = await http.get(
      Uri.parse('${AppConstants.baseUrl}$endpoint'),
      headers: headers,
    );
    return _parseResponse(response);
  }

  static Future<Map<String, dynamic>> put(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    final headers = await _authHeaders();
    final response = await http.put(
      Uri.parse('${AppConstants.baseUrl}$endpoint'),
      headers: headers,
      body: jsonEncode(body),
    );
    return _parseResponse(response);
  }

  static Future<Map<String, dynamic>> getProfile() {
    return get('/users/profile');
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String name,
    double? weight,
    double? height,
    double? weeklyGoalKm,
  }) {
    return put('/users/profile', {
      'name': name,
      'weight': weight,
      'height': height,
      'weekly_goal_km': weeklyGoalKm,
    });
  }

  static Future<Map<String, dynamic>> getStats() {
    return get('/runs/stats');
  }
}
