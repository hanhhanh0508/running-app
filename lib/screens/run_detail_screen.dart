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
  bool _analyzingAi = false;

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

  Future<void> _analyzeRunWithAi() async {
    if (_analyzingAi) return;
    setState(() => _analyzingAi = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      final runId = widget.run['id'];

      final response = await http.get(
        Uri.parse('${AppConstants.baseUrl}/ai/analyze-run/$runId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (!mounted) return;
      setState(() => _analyzingAi = false);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final analysis = data['analysis']?.toString() ?? 'Chưa có nhận xét.';

        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.white,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (ctx) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 17,
                      backgroundColor: Color(0xFFFF5722),
                      child: Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'AI Coach phân tích buổi chạy',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const Divider(height: 20),
                SelectableText(
                  analysis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    height: 1.5,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        throw 'Không thể phân tích buổi chạy này.';
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _analyzingAi = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi AI phân tích: $e')),
      );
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
                                urlTemplate: AppConstants.mapTileUrl,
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
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: _analyzingAi ? null : _analyzeRunWithAi,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _analyzingAi
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.auto_awesome, color: Color(0xFFFF9800), size: 19),
                      label: const Text(
                        'AI Coach đánh giá buổi chạy này',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
                    ),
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