
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'Running App',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Xin chào! 👋',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Hôm nay bạn đã sẵn sàng chạy bộ chưa?',
              style: TextStyle(fontSize: 15, color: Colors.grey),
            ),
            const SizedBox(height: 25),

            // Thẻ bắt đầu chạy bộ
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.directions_run,
                    color: Colors.white,
                    size: 45,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Bắt đầu hành trình',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Theo dõi quãng đường chạy của bạn.',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, '/tracking');
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Bắt đầu chạy'),
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.blue,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Tổng quan hoạt động',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            Row(
              children: [
                _buildCard(
                  icon: Icons.route,
                  title: 'Quãng đường',
                  value: '0 km',
                  color: Colors.orange,
                ),
                const SizedBox(width: 12),
                _buildCard(
                  icon: Icons.timer,
                  title: 'Thời gian',
                  value: '0 phút',
                  color: Colors.green,
                ),
              ],
            ),

            const SizedBox(height: 15),

            Row(
              children: [
                _buildCard(
                  icon: Icons.local_fire_department,
                  title: 'Calo',
                  value: '0 kcal',
                  color: Colors.red,
                ),
                const SizedBox(width: 12),
                _buildCard(
                  icon: Icons.emoji_events,
                  title: 'Buổi chạy',
                  value: '0',
                  color: Colors.purple,
                ),
              ],
            ),

            const SizedBox(height: 25),

            const Text(
              'Hãy duy trì thói quen chạy bộ mỗi ngày nhé! 💪',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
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
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
