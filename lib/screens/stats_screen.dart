import 'package:fl_chart/fl_chart.dart';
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

  String _formatPace(dynamic paceSeconds) {
    final total = (paceSeconds as num?)?.toInt() ?? 0;
    if (total <= 0) return '--:--';
    final mins = total ~/ 60;
    final secs = total % 60;
    return '$mins:${secs.toString().padLeft(2, '0')} /km';
  }

  String _formatDay(String date) {
    final parsed = DateTime.tryParse(date);
    if (parsed == null) return date;

    const weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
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
                  const Icon(Icons.error_outline, size: 50, color: Colors.red),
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
          final avgPace = summary['avg_pace_seconds_per_km'] ?? 0;
          final rawGoal = (summary['weekly_goal_km'] as num?)?.toDouble() ?? 10.0;
          final weeklyGoalKm = rawGoal > 0 ? rawGoal : 10.0;

          final progress = (distance / weeklyGoalKm).clamp(0.0, 1.0);
          final percent = (distance / weeklyGoalKm) * 100.0;
          final remaining = (weeklyGoalKm - distance).clamp(0.0, double.infinity);

          double maxDistance = 0;
          for (final item in days) {
            final value = (item is Map ? (item['distance_km'] as num?) : null)
                    ?.toDouble() ??
                0.0;
            if (value > maxDistance) maxDistance = value;
          }
          final maxY = maxDistance <= 0 ? 5.0 : (maxDistance * 1.25).ceilToDouble();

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
                      'Tổng quãng đường',
                      '${distance.toStringAsFixed(2)} km',
                      Icons.route,
                      Colors.blue,
                    ),
                    const SizedBox(width: 12),
                    _summaryCard(
                      'Số buổi chạy',
                      '$totalRuns buổi',
                      Icons.directions_run,
                      Colors.purple,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    _summaryCard(
                      'Tổng Calo',
                      '${calories.toStringAsFixed(0)} kcal',
                      Icons.local_fire_department,
                      Colors.orange,
                    ),
                    const SizedBox(width: 12),
                    _summaryCard(
                      'Pace trung bình',
                      _formatPace(avgPace),
                      Icons.speed,
                      Colors.green,
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Thẻ tiến độ mục tiêu tuần
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.flag, color: Color(0xFFFF5722), size: 22),
                              SizedBox(width: 8),
                              Text(
                                'Mục tiêu tuần',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: (progress >= 1.0
                                      ? Colors.green
                                      : const Color(0xFFFF5722))
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${percent.toStringAsFixed(0)}%',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: progress >= 1.0
                                    ? Colors.green
                                    : const Color(0xFFFF5722),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${distance.toStringAsFixed(2)} / ${weeklyGoalKm.toStringAsFixed(1)} km',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            progress >= 1.0
                                ? Colors.green
                                : const Color(0xFFFF5722),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        progress >= 1.0
                            ? 'Đã hoàn thành mục tiêu tuần!'
                            : 'Còn thiếu ${remaining.toStringAsFixed(2)} km để đạt mục tiêu',
                        style: TextStyle(
                          fontSize: 13,
                          color: progress >= 1.0 ? Colors.green : Colors.grey[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tổng thời gian: ${_formatDuration(duration)}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 26),

                const Text(
                  'Quãng đường từng ngày',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Đơn vị: km (7 ngày gần nhất)',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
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
                          child: BarChart(
                            BarChartData(
                              maxY: maxY,
                              minY: 0,
                              gridData: FlGridData(
                                show: true,
                                drawVerticalLine: false,
                                getDrawingHorizontalLine: (value) => FlLine(
                                  color: Colors.grey.shade200,
                                  strokeWidth: 1,
                                ),
                              ),
                              borderData: FlBorderData(show: false),
                              barTouchData: BarTouchData(
                                enabled: true,
                                touchTooltipData: BarTouchTooltipData(
                                  getTooltipColor: (_) => const Color(0xFF0F172A),
                                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                    final raw = groupIndex >= 0 && groupIndex < days.length
                                        ? days[groupIndex]
                                        : null;
                                    final dateStr = raw is Map
                                        ? raw['date']?.toString() ?? ''
                                        : '';
                                    return BarTooltipItem(
                                      '${_formatDay(dateStr)}\n${rod.toY.toStringAsFixed(2)} km',
                                      const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              titlesData: FlTitlesData(
                                topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 34,
                                    getTitlesWidget: (value, meta) {
                                      return Text(
                                        value.toStringAsFixed(value % 1 == 0 ? 0 : 1),
                                        style: const TextStyle(
                                          color: Colors.grey,
                                          fontSize: 11,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 28,
                                    getTitlesWidget: (value, meta) {
                                      final idx = value.toInt();
                                      if (idx < 0 || idx >= days.length) {
                                        return const SizedBox.shrink();
                                      }
                                      final raw = days[idx];
                                      final dateStr = raw is Map
                                          ? raw['date']?.toString() ?? ''
                                          : '';
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Text(
                                          _formatDay(dateStr),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              barGroups: List.generate(days.length, (index) {
                                final raw = days[index];
                                final mapItem = raw is Map
                                    ? raw
                                    : const <String, dynamic>{};
                                final itemDistance =
                                    (mapItem['distance_km'] as num?)?.toDouble() ??
                                        0.0;

                                return BarChartGroupData(
                                  x: index,
                                  barRods: [
                                    BarChartRodData(
                                      toY: itemDistance,
                                      width: 20,
                                      color: const Color(0xFFFF5722),
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(6),
                                      ),
                                    ),
                                  ],
                                );
                              }),
                            ),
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
                            color: Color(0xFFFF5722),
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
                              color: Color(0xFFFF5722),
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
