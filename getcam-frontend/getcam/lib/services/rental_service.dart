
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api.dart';

class RentalService {
  static const String _tokenKey = 'auth_token';

  Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);

    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<List<dynamic>> getMyRentals() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/rentals/my-rentals'),
      headers: await _headers(),
    );

    final data = _decode(response.body);

    if (response.statusCode == 200) {
      return data?['rentals'] as List<dynamic>? ?? [];
    }

    throw Exception(
      data?['message'] ?? 'Gagal mengambil riwayat penyewaan',
    );
  }

  Future<Map<String, dynamic>> getRentalById(int rentalId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/rentals/$rentalId'),
      headers: await _headers(),
    );

    final data = _decode(response.body);

    if (response.statusCode == 200 && data != null) {
      return data;
    }

    throw Exception(
      data?['message'] ?? 'Gagal mengambil detail penyewaan',
    );
  }

  Map<String, dynamic>? _decode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
