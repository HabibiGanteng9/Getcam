import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api.dart';
import '../models/product_model.dart';

class ProductService {
  static const String _tokenKey = 'auth_token';

  Future<List<Product>> getProducts({
    required String branchId,
    int? categoryId,
    String? query,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);

    final params = <String, String>{'branch_id': branchId};
    if (categoryId != null) params['category_id'] = categoryId.toString();
    if (query != null && query.trim().isNotEmpty) params['q'] = query.trim();

    final uri = Uri.parse(ApiConfig.products).replace(queryParameters: params);
    final headers = _buildHeaders(token);

    final response = await http.get(uri, headers: headers);

    if (response.statusCode == 200) {
      final data = _tryDecode(response.body);
      if (data != null && data['products'] is List) {
        return (data['products'] as List)
            .whereType<Map<String, dynamic>>()
            .map(Product.fromJson)
            .toList();
      }
      return [];
    }

    final message = response.statusCode == 401
        ? 'Sesi habis, silakan login kembali'
        : 'Gagal memuat produk (${response.statusCode})';
    throw Exception(message);
  }


Future<Map<String, dynamic>?> simulatePayment({
  required int rentalId,
  required String metodePembayaran,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString(_tokenKey);

  final uri = Uri.parse(
    '${ApiConfig.baseUrl}/rentals/$rentalId/payment',
  );

  final headers = {
    ..._buildHeaders(token),
    'Content-Type': 'application/json',
  };

  final response = await http.post(
    uri,
    headers: headers,
    body: jsonEncode({
      'metode_pembayaran': metodePembayaran,
    }),
  );

  final data = _tryDecode(response.body);

  if (response.statusCode == 200) {
    return data;
  }

  throw Exception(
    data?['message'] ??
        'Gagal melakukan pembayaran (${response.statusCode})',
  );
}


  Future<Map<String, dynamic>?> checkProductAvailability({
    required int productId,
    required String branchId,
    required String tanggalMulai,
    required String tanggalSelesai,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);

    final uri = Uri.parse(
        '${ApiConfig.products}/$productId/availability')
        .replace(queryParameters: {
      'branch_id': branchId,
      'tanggal_mulai': tanggalMulai,
      'tanggal_selesai': tanggalSelesai,
    });

    final headers = _buildHeaders(token);
    final response = await http.get(uri, headers: headers);

    if (response.statusCode == 200) {
      final data = _tryDecode(response.body);
      return data;
    }

    // Even on error, try to return some data for UI handling
    // Some backends return 404 if no stock records
    if (response.statusCode == 404) {
      return {'stok_tersedia': 0, 'stok_total': 0, 'stok_disewa': 0};
    }

    throw Exception('Gagal cek ketersediaan (${response.statusCode})');
  }

  Future<Map<String, dynamic>?> createRental({
    required String branchId,
    required List<Map<String, dynamic>> products,
    required String tanggalMulai,
    required String tanggalSelesai,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);

    final uri = Uri.parse('${ApiConfig.baseUrl}/rentals');

    // Build request body matching backend expected format
    final List<Map<String, dynamic>> productsBody = products
        .where((p) => p['product_id'] != null && p['jumlah'] != null)
        .map((p) => {
              'product_id': p['product_id'],
              'jumlah': p['jumlah'],
            })
        .toList();

    final body = {
      'branch_id': branchId,
      'tanggal_mulai': tanggalMulai,
      'tanggal_selesai': tanggalSelesai,
      'products': productsBody,
    };

    final headers = {
      ..._buildHeaders(token),
      'Content-Type': 'application/json',
    };

    final response = await http.post(
      uri,
      headers: headers,
      body: jsonEncode(body),
    );

    if (response.statusCode == 201) {
      final data = _tryDecode(response.body);
      return data;
    }

    final message =
        response.statusCode == 400
            ? 'Data penyewaan tidak lengkap: ${_getErrorMessage(response.body)}'
            : 'Gagal membuat penyewaan (${response.statusCode})';
    throw Exception(message);
  }

  String _getErrorMessage(String body) {
    try {
      final data = _tryDecode(body);
      return data?['message'] ?? 'Unknown error';
    } catch (_) {
      return 'Unknown error';
    }
  }

  Map<String, String> _buildHeaders(String? token) {
    final headers = <String, String>{};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Map<String, dynamic>? _tryDecode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }
}