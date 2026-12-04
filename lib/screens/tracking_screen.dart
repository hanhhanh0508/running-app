 import 'dart:async';
 import 'profile_screen.dart';
 import 'stats_screen.dart';

 import 'package:flutter/material.dart';
 import 'package:geolocator/geolocator.dart';
 import 'package:flutter_map/flutter_map.dart';
 import 'package:latlong2/latlong.dart';

 class TrackingScreen extends StatefulWidget {
   const TrackingScreen({super.key});

   @override
   State<TrackingScreen> createState() => _TrackingScreenState();
 }

 class _TrackingScreenState extends State<TrackingScreen> {
   final MapController _mapController = MapController();

   LatLng? _currentPosition;
   String? _error;
   bool _loading = true;
   bool _mapReady = false;
     StreamSubscription<Position>? _positionSubscription;

   @override
   void initState() {
     super.initState();
     _loadCurrentLocation();
   }

   @override
   void dispose() {
     _positionSubscription?.cancel();
     super.dispose();
   }

   void _startLocationUpdates() {
     _positionSubscription?.cancel();
     _positionSubscription = Geolocator.getPositionStream(
       locationSettings: const LocationSettings(
         accuracy: LocationAccuracy.high,
         distanceFilter: 5,
       ),
     ).listen(
       (position) {
         if (!mounted) return;

         final latLng = LatLng(position.latitude, position.longitude);
         setState(() {
           _currentPosition = latLng;
           _loading = false;
         });

         if (_mapReady) {
           _mapController.move(latLng, _mapController.camera.zoom);
         }
       },
       onError: (Object error) {
         if (!mounted) return;
         setState(() {
           _error = error.toString();
           _loading = false;
         });
       },
     );
   }

   Future<void> _loadCurrentLocation() async {
     if (mounted) {
       setState(() {
         _loading = true;
         _error = null;
       });
     }

     try {
       final serviceEnabled = await Geolocator.isLocationServiceEnabled();
       if (!serviceEnabled) {
         throw 'Vui lòng bật GPS (dịch vụ vị trí) trên thiết bị.';
       }

       var permission = await Geolocator.checkPermission();
       if (permission == LocationPermission.denied) {
         permission = await Geolocator.requestPermission();
       }
       if (permission == LocationPermission.denied) {
         throw 'Bạn đã từ chối quyền truy cập vị trí.';
       }
       if (permission == LocationPermission.deniedForever) {
         throw 'Quyền vị trí bị chặn. Hãy bật lại trong Cài đặt.';
       }

       final position = await Geolocator.getCurrentPosition(
         locationSettings: const LocationSettings(
           accuracy: LocationAccuracy.high,
         ),
       );

       final latLng = LatLng(position.latitude, position.longitude);

       if (!mounted) return;
       setState(() {
         _currentPosition = latLng;
         _loading = false;
       });

       if (_mapReady) {
         _mapController.move(latLng, 16);
       }
       _startLocationUpdates();
     } catch (e) {
       if (!mounted) return;
       setState(() {
         _error = e.toString();
         _loading = false;
       });
     }
   }

   void _moveToCurrentLocation() {
     if (_currentPosition != null && _mapReady) {
       _mapController.move(_currentPosition!, 16);
     }
   }

   @override
   Widget build(BuildContext context) {
     return Scaffold(
       appBar: AppBar(
  title: const Text('Theo dõi chạy bộ'),
  actions: [
    IconButton(
      tooltip: 'Thống kê',
      icon: const Icon(Icons.bar_chart),
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const StatsScreen(),
          ),
        );
      },
    ),
    IconButton(
      tooltip: 'Hồ sơ',
      icon: const Icon(Icons.person),
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const ProfileScreen(),
          ),
        );
      },
    ),
  ],
),
       body: _buildBody(),
       floatingActionButton: _currentPosition != null && !_loading
           ? FloatingActionButton(
               onPressed: _moveToCurrentLocation,
               child: const Icon(Icons.my_location),
             )
           : null,
     );
   }

   Widget _buildBody() {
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
               Text(
                 _error ?? 'Không lấy được vị trí.',
                 textAlign: TextAlign.center,
               ),
               const SizedBox(height: 16),
               ElevatedButton(
                 onPressed: _loadCurrentLocation,
                 child: const Text('Thử lại'),
               ),
             ],
           ),
         ),
       );
     }

     return FlutterMap(
       mapController: _mapController,
       options: MapOptions(
         initialCenter: _currentPosition!,
         initialZoom: 16,
         onMapReady: () {
           _mapReady = true;
         },
       ),
       children: [
         TileLayer(
           urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
           userAgentPackageName: 'com.example.running_app',
         ),
         MarkerLayer(
           markers: [
             Marker(
               point: _currentPosition!,
               width: 50,
               height: 50,
               child: const Icon(
                 Icons.location_pin,
                 color: Colors.red,
                 size: 45,
               ),
             ),
           ],
         ),
         RichAttributionWidget(
           attributions: [
             TextSourceAttribution('OpenStreetMap contributors'),
           ],
         ),
       ],
     );
   }
 }