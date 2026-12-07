import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => ProfileScreenState();
}

class ProfileScreenState extends State<ProfileScreen> {
  late Future<Map<String, dynamic>> _profileFuture;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() {
    _profileFuture = ApiService.getProfile().then((data) async {
      final weight = (data['user']?['weight'] as num?)?.toDouble();
      final prefs = await SharedPreferences.getInstance();
      if (weight != null && weight > 0) {
        await prefs.setDouble('user_weight_kg', weight);
      } else {
        await prefs.remove('user_weight_kg');
      }
      return data;
    });
  }

  String _formatBmi(double? weightKg, double? heightCm) {
    if (weightKg == null || heightCm == null || weightKg <= 0 || heightCm <= 0) {
      return 'Cập nhật cân nặng & chiều cao để tính BMI';
    }
    final heightM = heightCm / 100.0;
    final bmi = weightKg / (heightM * heightM);
    String category;
    if (bmi < 18.5) {
      category = 'Thiếu cân';
    } else if (bmi < 25.0) {
      category = 'Bình thường';
    } else if (bmi < 30.0) {
      category = 'Thừa cân';
    } else {
      category = 'Béo phì';
    }
    return '${bmi.toStringAsFixed(1)} ($category)';
  }

  Future<void> refresh() async {
    setState(_loadProfile);
    await _profileFuture;
  }

  String _formatCreatedAt(dynamic rawDate) {
    if (rawDate == null) return 'Chưa có dữ liệu';
    final parsed = DateTime.tryParse(rawDate.toString());
    if (parsed == null) return rawDate.toString();
    final local = parsed.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }

  Future<void> _showEditProfileDialog(Map<String, dynamic> user) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: user['name']?.toString() ?? '');
    final weightVal = (user['weight'] as num?)?.toDouble();
    final heightVal = (user['height'] as num?)?.toDouble();
    final goalVal = (user['weekly_goal_km'] as num?)?.toDouble() ?? 10.0;

    final weightCtrl = TextEditingController(
      text: weightVal != null ? weightVal.toStringAsFixed(1) : '',
    );
    final heightCtrl = TextEditingController(
      text: heightVal != null ? heightVal.toStringAsFixed(0) : '',
    );
    final goalCtrl = TextEditingController(text: goalVal.toStringAsFixed(1));

    bool isSaving = false;

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Chỉnh sửa hồ sơ'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Họ và tên',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Vui lòng nhập họ và tên';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Cân nặng (kg)',
                          hintText: 'Ví dụ: 55.5',
                          prefixIcon: Icon(Icons.monitor_weight_outlined),
                        ),
                        validator: (val) {
                          final trimmed = val?.trim() ?? '';
                          if (trimmed.isEmpty) return null;
                          final numVal = double.tryParse(trimmed);
                          if (numVal == null || numVal <= 0 || numVal > 300) {
                            return 'Nhập cân nặng hợp lệ (1 - 300 kg)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: heightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Chiều cao (cm)',
                          hintText: 'Ví dụ: 165',
                          prefixIcon: Icon(Icons.height),
                        ),
                        validator: (val) {
                          final trimmed = val?.trim() ?? '';
                          if (trimmed.isEmpty) return null;
                          final numVal = double.tryParse(trimmed);
                          if (numVal == null || numVal <= 0 || numVal > 300) {
                            return 'Nhập chiều cao hợp lệ (1 - 300 cm)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: goalCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Mục tiêu tuần (km)',
                          hintText: 'Ví dụ: 15',
                          prefixIcon: Icon(Icons.flag_outlined),
                        ),
                        validator: (val) {
                          final trimmed = val?.trim() ?? '';
                          final numVal = double.tryParse(trimmed);
                          if (numVal == null || numVal <= 0 || numVal > 1000) {
                            return 'Nhập mục tiêu tuần hợp lệ (1 - 1000 km)';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(dialogCtx, false),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!(formKey.currentState?.validate() ?? false)) return;
                          setDialogState(() => isSaving = true);
                          try {
                            final weightText = weightCtrl.text.trim();
                            final heightText = heightCtrl.text.trim();
                            final goalText = goalCtrl.text.trim();

                            await ApiService.updateProfile(
                              name: nameCtrl.text.trim(),
                              weight: weightText.isEmpty
                                  ? null
                                  : double.parse(weightText),
                              height: heightText.isEmpty
                                  ? null
                                  : double.parse(heightText),
                              weeklyGoalKm: double.parse(goalText),
                            );

                            if (!dialogCtx.mounted) return;
                            Navigator.pop(dialogCtx, true);
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                            if (!ctx.mounted) return;
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text('Lỗi: $e'),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5722),
                    foregroundColor: Colors.white,
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Lưu thay đổi'),
                ),
              ],
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    weightCtrl.dispose();
    heightCtrl.dispose();
    goalCtrl.dispose();

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cập nhật hồ sơ thành công!'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
      await refresh();
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi tài khoản?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Đăng xuất', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('jwt_token');
      await prefs.remove('user_weight_kg');
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F7FA),
      child: FutureBuilder<Map<String, dynamic>>(
        future: _profileFuture,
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
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => setState(_loadProfile),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            );
          }

          final rawUser = snapshot.data?['user'];
          final user =
              rawUser is Map ? Map<String, dynamic>.from(rawUser) : null;

          if (user == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Không tìm thấy thông tin người dùng.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => setState(_loadProfile),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            );
          }

          final weight = (user['weight'] as num?)?.toDouble();
          final height = (user['height'] as num?)?.toDouble();
          final weeklyGoalKm =
              (user['weekly_goal_km'] as num?)?.toDouble() ?? 10.0;

          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 16),
                const CircleAvatar(
                  radius: 52,
                  backgroundColor: Color(0xFFFF5722),
                  child: Icon(Icons.person, size: 60, color: Colors.white),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    user['name']?.toString() ?? 'Người dùng',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Center(
                  child: Text(
                    'Thành viên Running App',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: () => _showEditProfileDialog(user),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text(
                      'Chỉnh sửa hồ sơ',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF5722),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                _profileItem(
                  Icons.person_outline,
                  'Họ và tên',
                  user['name']?.toString() ?? '',
                ),
                _profileItem(
                  Icons.email_outlined,
                  'Email',
                  user['email']?.toString() ?? '',
                ),
                _profileItem(
                  Icons.monitor_weight_outlined,
                  'Cân nặng',
                  weight != null
                      ? '${weight.toStringAsFixed(1)} kg'
                      : 'Chưa cập nhật',
                ),
                _profileItem(
                  Icons.height,
                  'Chiều cao',
                  height != null
                      ? '${height.toStringAsFixed(0)} cm'
                      : 'Chưa cập nhật',
                ),
                _profileItem(
                  Icons.health_and_safety_outlined,
                  'Chỉ số BMI',
                  _formatBmi(weight, height),
                ),
                _profileItem(
                  Icons.flag_outlined,
                  'Mục tiêu tuần',
                  '${weeklyGoalKm.toStringAsFixed(1)} km / tuần',
                ),
                _profileItem(
                  Icons.badge_outlined,
                  'Mã người dùng',
                  user['id']?.toString() ?? '',
                ),
                _profileItem(
                  Icons.calendar_today,
                  'Ngày tạo tài khoản',
                  _formatCreatedAt(user['created_at']),
                ),
                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout, color: Colors.redAccent),
                    label: const Text(
                      'Đăng xuất',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.redAccent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Kéo xuống để làm mới thông tin hồ sơ.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _profileItem(IconData icon, String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFFF5722), size: 27),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
