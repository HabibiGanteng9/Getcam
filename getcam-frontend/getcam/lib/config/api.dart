import 'package:flutter/foundation.dart';

class ApiConfig {
  // Use localhost for web, 10.0.2.2 for Android emulator
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:3000/api';
    }
    // For Android emulator, 10.0.2.2 maps to host's 127.0.0.1
    return 'http://10.0.2.2:3000/api';
  }

  static String get authLogin => '$baseUrl/auth/login';
  static String get authRegister => '$baseUrl/auth/register';
  static String get authForgotPassword => '$baseUrl/auth/forgot-password';
  static String get authResetPassword => '$baseUrl/auth/reset-password';
  static String get products => '$baseUrl/products';
  static String get profile => '$baseUrl/users/profile';
}