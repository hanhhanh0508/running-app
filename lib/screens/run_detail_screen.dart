import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/constants.dart';

class RunDetailScreen extends StatefulWidget {
  final Map<String, dynamic> run;

  const RunDetailScreen({super.key, required this.run});

  @override
  State<RunDetailScreen> createState() => _RunDetailScreenState();
}

class _RunDetailScreenState extends State<RunDetailScreen> {
  List<LatLng> _routePoints = [];
  bool _loading = true;
  String? _error;

  static const String geoapifyApiKey = '10072f18dbea4d749606600ca849d3e0';

  @override
  void initState() {
    super.initState();
    _fetchCoordinates();
  }

  Future<void> _fetchCoordinates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      final runId = widget.run['id'];

      final response = await http.get(
        Uri.parse('${AppConstants.baseUrl}/runs/$runId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final coords = data['coordinates'] as List<dynamic>;
        setState(() {
          _routePoints = coords
              .map((c) => LatLng(
                    (c['latitude'] as num).toDouble(),
                    (c['longitude'] as num).toDouble(),
                  ))
              .toList();
          _loading = false;
        });
      } else {
        throw 'Không tải được dữ liệu lộ trình.';
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _deleteCurrentRun() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa buổi chạy'),
        content: const Text('Bạn có chắc chắn muốn xóa buổi chạy này không?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    final runId = widget.run['id'];

    final response = await http.delete(
      Uri.parse('${AppConstants.baseUrl}/runs/$runId'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200 && mounted) {
      Navigator.pop(context, true); // Trả về true để HistoryScreen tự tải lại danh sách
    }
  }

  String _formatDuration(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatPace(int paceSeconds) {
    if (paceSeconds <= 0) return '--:--';
    final mins = paceSeconds ~/ 60;
    final secs = paceSeconds % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final distanceMeters = (widget.run['total_distance_meters'] as num?)?.toDouble() ?? 0.0;
    final durationSeconds = (widget.run['duration_seconds'] as num?)?.toInt() ?? 0;
    final paceSeconds = (widget.run['avg_pace_seconds_per_km'] as num?)?.toInt() ?? 0;
    final calories = (widget.run['calories_burned'] as num?)?.toDouble() ?? 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.run['title'] ?? 'Chi tiết buổi chạy'),
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            tooltip: 'Xóa buổi chạy',
            onPressed: _deleteCurrentRun,
          ),
        ],
      ),
      body: Column(
        children: [
          // Bản đồ vẽ lại lộ trình đã chạy
          Expanded(
            flex: 3,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : _routePoints.isEmpty
                        ? const Center(child: Text('Buổi chạy này chưa có dữ liệu tọa độ GPS.'))
                        : FlutterMap(
                            options: MapOptions(
                              initialCenter: _routePoints[_routePoints.length ~/ 2],
                              initialZoom: 16.5,
                            ),
                            children: [
                              TileLayer(
                                urlTemplate:
                                    'https://maps.geoapify.com/v1/tile/osm-bright/{z}/{x}/{y}.png?apiKey=$geoapifyApiKey',
                                userAgentPackageName: 'com.example.running_app',
                              ),
                              if (_routePoints.length >= 2)
                                PolylineLayer(
                                  polylines: [
                                    Polyline(
                                      points: _routePoints,
                                      strokeWidth: 6.0,
                                      color: Colors.deepOrange,
                                    ),
                                  ],
                                ),
                              MarkerLayer(
                                markers: [
                                  // Điểm xuất phát (Xanh lá)
                                  Marker(
                                    point: _routePoints.first,
                                    width: 28,
                                    height: 28,
                                    child: const Icon(Icons.play_circle_fill,
                                        color: Colors.green, size: 28),
                                  ),
                                  // Điểm kết thúc (Đỏ)
                                  Marker(
                                    point: _routePoints.last,
                                    width: 28,
                                    height: 28,
                                    child: const Icon(Icons.flag_circle,
                                        color: Colors.red, size: 28),
                                  ),
                                ],
                              ),
                            ],
                          ),
          ),

          // Bảng tổng kết thông số
          Expanded(
            flex: 2,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statBox('QUÃNG ĐƯỜNG', '${(distanceMeters / 1000).toStringAsFixed(2)} km'),
                      _statBox('THỜI GIAN', _formatDuration(durationSeconds)),
                    ],
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statBox('PACE TB', '${_formatPace(paceSeconds)} /km'),
                      _statBox('CALO TIÊU THỤ', '${calories.toStringAsFixed(1)} kcal'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      ],
    );
  }
}