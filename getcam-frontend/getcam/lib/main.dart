import 'package:flutter/material.dart';
import 'config/theme.dart';
import 'models/user_model.dart';
import 'services/auth_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';

void main() {
  runApp(const GetCamApp());
}

class GetCamApp extends StatefulWidget {
  const GetCamApp({super.key});

  @override
  State<GetCamApp> createState() => _GetCamAppState();
}

class _GetCamAppState extends State<GetCamApp> {
  User? _user;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInitialUser();
  }

  Future<void> _loadInitialUser() async {
    final user = await AuthService().getUser();
    if (!mounted) return;
    setState(() {
      _user = user;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const MaterialApp(
        home: Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return MaterialApp(
      title: 'GetCam',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: _user != null ? HomeScreen(user: _user!) : const LoginScreen(),
    );
  }
}