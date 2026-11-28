import 'package:flutter/material.dart';
import 'config/theme.dart';
import 'screens/auth/login_screen.dart';

void main() {
  runApp(const GetCamApp());
}

class GetCamApp extends StatelessWidget {
  const GetCamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GetCam',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const LoginScreen(),
    );
  }
}