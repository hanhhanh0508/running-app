
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => StatsScreenState();
}

class StatsScreenState extends State<StatsScreen> {
  late Future<Map<String, dynamic>> _statsFuture;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  void _loadStats() {
    _statsFuture = ApiService.getStats();
  }

  void reload() {
    if (!mounted) return;
    setState(_loadStats);
  }

  Future<void> _refresh() async {
    setState(_loadStats);
    await _statsFuture;
  }

  String _formatDuration(dynamic seconds) {
    final total = (seconds as num?)?.toInt() ?? 0;
    final hours = total ~/ 3600;
    final minutes = (total % 3600) ~/ 60;

    if (hours > 0) return '$hours giờ $minutes phút';
    return '$minutes phút';
  }

  String _formatDay(String date) {
    final parsed = DateTime.tryParse(date);
    if (parsed == null) return date;

    const weekdays = [
      'T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'
    ];

    return weekdays[parsed.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F7FA),
      child: FutureBuilder<Map<String, dynamic>>(
        future: _statsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline,
                      size: 50, color: Colors.red),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => setState(_loadStats),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            );
          }

          final data = snapshot.data ?? const <String, dynamic>{};
          final rawSummary = data['summary'];
          final summary = rawSummary is Map
              ? Map<String, dynamic>.from(rawSummary)
              : const <String, dynamic>{};
          final rawDays = data['days'];
          final days = rawDays is List ? rawDays : const <dynamic>[];

          final totalRuns = (summary['total_runs'] as num?)?.toInt() ?? 0;
          final distance =
              (summary['total_distance_km'] as num?)?.toDouble() ?? 0.0;
          final duration = summary['total_duration_seconds'] ?? 0;
          final calories =
              (summary['total_calories'] as num?)?.toDouble() ?? 0.0;

          double maxDistance = 0;
          for (final item in days) {
            final value = (item is Map ? (item['distance_km'] as num?) : null)
                    ?.toDouble() ??
                0.0;
            if (value > maxDistance) maxDistance = value;
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Tổng quan 7 ngày gần nhất',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 18),

                Row(
                  children: [
                    _summaryCard(
                      'Quãng đường',
                      '${distance.toStringAsFixed(2)} km',
                      Icons.route,
                      Colors.blue,
                    ),
                    const SizedBox(width: 12),
                    _summaryCard(
                      'Thời gian',
                      _formatDuration(duration),
                      Icons.timer,
                      Colors.green,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    _summaryCard(
                      'Calo',
                      '${calories.toStringAsFixed(0)} kcal',
                      Icons.local_fire_department,
                      Colors.orange,
                    ),
                    const SizedBox(width: 12),
                    _summaryCard(
                      'Buổi chạy',
                      '$totalRuns',
                      Icons.directions_run,
                      Colors.purple,
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                const Text(
                  'Quãng đường từng ngày',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Đơn vị: km',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: days.isEmpty
                      ? const SizedBox(
                          height: 120,
                          child: Center(
                            child: Text(
                              'Chưa có dữ liệu thống kê.',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        )
                      : SizedBox(
                          height: 220,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: days.map<Widget>((item) {
                              final mapItem = item is Map
                                  ? item
                                  : const <String, dynamic>{};
                              final itemDistance =
                                  (mapItem['distance_km'] as num?)?.toDouble() ??
                                      0.0;
                              final itemDate =
                                  mapItem['date']?.toString() ?? '';

                              final height = maxDistance == 0
                                  ? 0.0
                                  : (itemDistance / maxDistance) * 125;

                              return Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      itemDistance.toStringAsFixed(1),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      width: 23,
                                      height: height < 3 ? 3 : height,
                                      decoration: BoxDecoration(
                                        color: Colors.blue,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _formatDay(itemDate),
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                ),

                const SizedBox(height: 25),

                const Text(
                  'Chi tiết từng ngày',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),

                if (days.isEmpty)
                  const Text(
                    'Không có hoạt động nào trong 7 ngày qua.',
                    style: TextStyle(color: Colors.grey),
                  )
                else
                  ...days.map<Widget>((item) {
                    final mapItem =
                        item is Map ? item : const <String, dynamic>{};
                    final itemDate = mapItem['date']?.toString() ?? '';
                    final itemDistance =
                        (mapItem['distance_km'] as num?)?.toDouble() ?? 0.0;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.directions_run,
                            color: Colors.blue,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${_formatDay(itemDate)} - $itemDate',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${itemDistance.toStringAsFixed(2)} km',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
