import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/constants.dart';
import 'run_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => HistoryScreenState();
}

class HistoryScreenState extends State<HistoryScreen> with WidgetsBindingObserver {
  List<dynamic> _runs = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fetchRuns();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void reload({bool silent = true}) {
    if (!mounted) return;
    _fetchRuns(silent: silent);
  }

  // Tự động đồng bộ ngay lập tức khi người dùng quay lại tab Web hoặc mở lại app
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _fetchRuns(silent: true);
    }
  }

  Future<void> _fetchRuns({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');

      final response = await http.get(
        Uri.parse('${AppConstants.baseUrl}/runs'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (!mounted) return;
        setState(() {
          _runs = data['runs'] ?? [];
          _loading = false;
          _error = null;
        });
      } else if (!silent) {
        throw 'Không thể tải lịch sử chạy bộ.';
      }
    } catch (e) {
      if (!mounted || silent) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _deleteRun(int runId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa buổi chạy'),
        content: const Text('Bạn có chắc chắn muốn xóa buổi chạy này khỏi lịch sử?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');

      final response = await http.delete(
        Uri.parse('${AppConstants.baseUrl}/runs/$runId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã xóa buổi chạy!')),
        );
        _fetchRuns(silent: true);
      } else {
        throw 'Xóa buổi chạy thất bại.';
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  String _formatDuration(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final mins = (totalSeconds % 3600) ~/ 60;
    final secs = totalSeconds % 60;
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  String _formatPace(int paceSeconds) {
    if (paceSeconds <= 0) return '--:--';
    final mins = paceSeconds ~/ 60;
    final secs = paceSeconds % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: () => _fetchRuns(), child: const Text('Thử lại')),
          ],
        ),
      );
    }
    if (_runs.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _fetchRuns(),
        child: ListView(
          children: const [
            SizedBox(height: 180),
            Center(
              child: Text(
                'Bạn chưa có buổi chạy nào được lưu.\nHãy bắt đầu chặng chạy đầu tiên ngay!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 15),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _fetchRuns(),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _runs.length,
        itemBuilder: (context, index) {
          final run = _runs[index];
          final distKm =
              ((run['total_distance_meters'] as num?)?.toDouble() ?? 0.0) / 1000.0;
          final duration = (run['duration_seconds'] as num?)?.toInt() ?? 0;
          final paceSec = (run['avg_pace_seconds_per_km'] as num?)?.toInt() ?? 0;
          final calories = (run['calories_burned'] as num?)?.toDouble() ?? 0.0;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            elevation: 3,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              leading: CircleAvatar(
                backgroundColor: Colors.deepOrange.withValues(alpha: 0.15),
                child: const Icon(Icons.directions_run, color: Colors.deepOrange),
              ),
              title: Text(
                run['title'] ?? 'Buổi chạy',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${distKm.toStringAsFixed(2)} km  •  ${_formatDuration(duration)}  •  Pace ${_formatPace(paceSec)}/km  •  ${calories.toStringAsFixed(0)} kcal',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                tooltip: 'Xóa buổi chạy',
                onPressed: () => _deleteRun(run['id']),
              ),
              onTap: () async {
                final deleted = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RunDetailScreen(run: run),
                  ),
                );
                if (deleted == true) {
                  _fetchRuns(silent: true);
                }
              },
            ),
          );
        },
      ),
    );
  }
}