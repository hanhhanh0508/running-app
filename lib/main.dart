import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config/constants.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/tracking_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConstants.init();

  // Đọc đúng key 'jwt_token' đã lưu ở LoginScreen
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('jwt_token');
  final isLoggedIn = token != null && token.isNotEmpty;

  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;
  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Running App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      // Nếu đã có jwt_token thì vào thẳng HomeScreen, ngược lại vào LoginScreen
      home: isLoggedIn ? const HomeScreen() : const LoginScreen(),
      routes: {
        '/tracking': (context) => const TrackingScreen(),
      },
      debugShowCheckedModeBanner: false,
    );
  }
}