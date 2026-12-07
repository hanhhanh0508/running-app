import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/constants.dart';

class TrackingScreen extends StatefulWidget {
  final VoidCallback? onRunSaved;

  const TrackingScreen({super.key, this.onRunSaved});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final MapController _mapController = MapController();
  final Distance _distanceCalculator = const Distance();

  StreamSubscription<Position>? _positionStream;
  Timer? _timer;

  LatLng? _currentPosition;
  final List<LatLng> _routePoints = [];

  String? _error;
  bool _loading = true;
  bool _followUser = true;
  bool _isRunning = false;
  bool _isSaving = false;

  int? _activeRunId; // ID của buổi chạy đang lưu trên PostgreSQL
  double _totalDistanceMeters = 0.0;
  int _elapsedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _initLocationTracking();
    _syncUserWeight();
  }

  Future<double> _syncUserWeight() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getDouble('user_weight_kg');
    if (cached != null && cached > 0) {
      return cached;
    }
    try {
      final token = prefs.getString('jwt_token');
      if (token == null || token.isEmpty) return 60.0;
      final response = await http.get(
        Uri.parse('${AppConstants.baseUrl}/users/profile'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final weight = (data['user']?['weight'] as num?)?.toDouble();
        if (weight != null && weight > 0) {
          await prefs.setDouble('user_weight_kg', weight);
          return weight;
        }
      }
    } catch (_) {}
    return 60.0;
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  Future<void> _initLocationTracking() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await Geolocator.openLocationSettings();
        await Future.delayed(const Duration(seconds: 1));
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          throw 'Bạn chưa bật Dịch vụ vị trí (GPS) trên thiết bị.';
        }
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw 'Ứng dụng cần quyền Vị trí để theo dõi chạy bộ.';
        }
      }

      if (permission == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
        throw 'Quyền vị trí đang bị chặn. Vui lòng cấp quyền trong Cài đặt rồi bấm Thử lại.';
      }

      final initialPos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      setState(() {
        _currentPosition = LatLng(initialPos.latitude, initialPos.longitude);
        _loading = false;
      });

      _positionStream?.cancel();
      _positionStream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 0,
        ),
      ).listen((Position position) {
        final newPoint = LatLng(position.latitude, position.longitude);
        if (!mounted) return;

        setState(() {
          if (_isRunning && _currentPosition != null) {
            final stepMeters = _distanceCalculator.as(
              LengthUnit.Meter,
              _currentPosition!,
              newPoint,
            );
            if (stepMeters >= 1.0 && stepMeters < 100.0) {
              _totalDistanceMeters += stepMeters;
              _routePoints.add(newPoint);
              _sendCoordinateToBackend(newPoint);
            }
          }
          _currentPosition = newPoint;
        });

        if (_followUser) {
          _mapController.move(newPoint, _mapController.camera.zoom);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  // Tạo buổi chạy mới trên Backend nếu chưa có _activeRunId
  Future<void> _createRunOnBackend() async {
    try {
      final token = await _getToken();
      if (token == null) return;

      final response = await http.post(
        Uri.parse('${AppConstants.baseUrl}/runs'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({}),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        _activeRunId = data['run']['id'];
        if (_currentPosition != null) {
          _sendCoordinateToBackend(_currentPosition!);
        }
      }
    } catch (e) {
      debugPrint('Lỗi tạo run trên server: $e');
    }
  }

  // Gửi từng điểm GPS lên bảng run_coordinates
  Future<void> _sendCoordinateToBackend(LatLng point) async {
    if (_activeRunId == null) return;
    try {
      final token = await _getToken();
      if (token == null) return;

      await http.post(
        Uri.parse('${AppConstants.baseUrl}/runs/$_activeRunId/coordinates'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'latitude': point.latitude,
          'longitude': point.longitude,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );
    } catch (e) {
      debugPrint('Lỗi gửi tọa độ: $e');
    }
  }

  Future<void> _toggleStartPause() async {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
    } else {
      setState(() {
        _isRunning = true;
        _followUser = true;
        if (_routePoints.isEmpty && _currentPosition != null) {
          _routePoints.add(_currentPosition!);
        }
      });

      if (_activeRunId == null) {
        await _createRunOnBackend();
      }

      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _elapsedSeconds++);
      });
    }
  }

  // Chốt kết quả buổi chạy lên bảng runs trong PostgreSQL (có hộp thoại xác nhận)
  Future<void> _finishAndSaveRun() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kết thúc & Lưu buổi chạy'),
        content: Text(
          'Bạn muốn lưu kết quả (${(_totalDistanceMeters / 1000).toStringAsFixed(2)} km - ${_formatDuration(_elapsedSeconds)}) vào lịch sử?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Chạy tiếp'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
            ),
            child: const Text('Lưu kết quả'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isSaving = true;
    });

    try {
      final token = await _getToken();
      if (token == null) throw 'Phiên đăng nhập hết hạn, vui lòng đăng nhập lại.';

      if (_activeRunId == null) {
        await _createRunOnBackend();
      }

      final distanceKm = _totalDistanceMeters / 1000.0;
      final avgPaceSeconds = distanceKm > 0.01 ? (_elapsedSeconds / distanceKm).round() : 0;
      // Tính calo tiêu thụ dựa trên cân nặng hồ sơ người dùng (mặc định 60 kg): ~1.036 kcal / kg / km
      final weightKg = await _syncUserWeight();
      final caloriesBurned = double.parse((distanceKm * weightKg * 1.036).toStringAsFixed(1));

      final response = await http.put(
        Uri.parse('${AppConstants.baseUrl}/runs/$_activeRunId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'total_distance_meters': _totalDistanceMeters,
          'duration_seconds': _elapsedSeconds,
          'avg_pace_seconds_per_km': avgPaceSeconds,
          'calories_burned': caloriesBurned,
        }),
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Đã lưu kết quả chạy bộ vào hệ thống!'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
        _resetRun();
        widget.onRunSaved?.call();
      } else {
        final data = jsonDecode(response.body);
        throw data['message'] ?? 'Lưu buổi chạy thất bại.';
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // Hộp thoại xác nhận trước khi hủy buổi chạy đang dở & xóa bản ghi nháp trên server
  Future<void> _confirmCancelRun() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hủy buổi chạy'),
        content: const Text(
          'Toàn bộ quãng đường và thời gian hiện tại sẽ bị xóa. Bạn chắc chắn chứ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Không'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hủy buổi chạy', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (_activeRunId != null) {
        try {
          final token = await _getToken();
          if (token != null) {
            await http.delete(
              Uri.parse('${AppConstants.baseUrl}/runs/$_activeRunId'),
              headers: {'Authorization': 'Bearer $token'},
            );
          }
        } catch (e) {
          debugPrint('Lỗi xóa bản ghi nháp: $e');
        }
      }
      _resetRun();
    }
  }

  void _resetRun() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _activeRunId = null;
      _elapsedSeconds = 0;
      _totalDistanceMeters = 0.0;
      _routePoints.clear();
    });
  }

  Future<void> _recenterToCurrentLocation() async {
    setState(() => _followUser = true);
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    final latest = LatLng(pos.latitude, pos.longitude);
    if (!mounted) return;
    setState(() => _currentPosition = latest);
    _mapController.move(latest, 17.0);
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

  String _formatPace() {
    if (_totalDistanceMeters < 10) return '--:--';
    final distanceKm = _totalDistanceMeters / 1000.0;
    final paceSeconds = (_elapsedSeconds / distanceKm).round();
    final mins = paceSeconds ~/ 60;
    final secs = paceSeconds % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final bool hasStarted = _elapsedSeconds > 0 || _routePoints.isNotEmpty;
    // Bỏ Scaffold & AppBar lồng nhau vì HomeScreen đã có AppBar chung
    return _buildBody(hasStarted);
  }

  Widget _buildBody(bool hasStarted) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null || _currentPosition == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error ?? 'Không lấy được vị trí.', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _initLocationTracking,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _currentPosition!,
            initialZoom: 17.0,
            onPositionChanged: (camera, hasGesture) {
              if (hasGesture && _followUser) {
                setState(() => _followUser = false);
              }
            },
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
                    color: Colors.blueAccent,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                if (_routePoints.isNotEmpty)
                  Marker(
                    point: _routePoints.first,
                    width: 24,
                    height: 24,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                    ),
                  ),
                Marker(
                  point: _currentPosition!,
                  width: 50,
                  height: 50,
                  child: const Icon(
                    Icons.navigation,
                    color: Colors.red,
                    size: 38,
                  ),
                ),
              ],
            ),
          ],
        ),

        // Cụm nút nổi bên phải bản đồ (Hủy buổi chạy + Định vị lại)
        Positioned(
          right: 16,
          bottom: 185,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasStarted && !_isRunning) ...[
                FloatingActionButton.small(
                  heroTag: 'btn_cancel_run',
                  onPressed: _isSaving ? null : _confirmCancelRun,
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.redAccent,
                  tooltip: 'Hủy buổi chạy',
                  child: const Icon(Icons.delete_outline),
                ),
                const SizedBox(height: 10),
              ],
              FloatingActionButton.small(
                heroTag: 'btn_recenter_map',
                onPressed: _recenterToCurrentLocation,
                backgroundColor: _followUser ? Colors.blue : Colors.white,
                foregroundColor: _followUser ? Colors.white : Colors.black87,
                tooltip: 'Vị trí của tôi',
                child: const Icon(Icons.my_location),
              ),
            ],
          ),
        ),

        Positioned(
          left: 16,
          right: 16,
          bottom: 20,
          child: Card(
            elevation: 6,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatItem('THỜI GIAN', _formatDuration(_elapsedSeconds)),
                      _buildStatItem(
                        'QUÃNG ĐƯỜNG',
                        '${(_totalDistanceMeters / 1000).toStringAsFixed(2)} km',
                      ),
                      _buildStatItem('PACE (phút/km)', _formatPace()),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: ElevatedButton.icon(
                            onPressed: _isSaving ? null : _toggleStartPause,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isRunning ? Colors.orange : Colors.green,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                            label: Text(
                              _isRunning
                                  ? 'TẠM DỪNG'
                                  : (hasStarted ? 'TIẾP TỤC' : 'BẮT ĐẦU CHẠY'),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ),
                        ),
                      ),
                      if (hasStarted && !_isRunning) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: ElevatedButton.icon(
                              onPressed: _isSaving ? null : _finishAndSaveRun,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.redAccent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: _isSaving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.stop_circle_outlined),
                              label: const Text(
                                'KẾT THÚC & LƯU',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}