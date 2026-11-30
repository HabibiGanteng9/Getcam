import 'dart:async';
import 'dart:convert';
import 'dart:io';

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

    try {
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final productsJson = data['products'];
        if (productsJson is List) {
          return productsJson
              .whereType<Map<String, dynamic>>()
              .map(Product.fromJson)
              .toList();
        }
        return [];
      }

      final data = _tryDecode(response.body);
      final message = data?['message']?.toString() ?? 'Gagal memuat produk (${response.statusCode})';
      throw Exception(message);
    } on SocketException {
      throw Exception('Tidak dapat terhubung ke server');
    } on TimeoutException {
      throw Exception('Permintaan timeout, coba lagi');
    } on http.ClientException {
      throw Exception('Tidak dapat terhubung ke server');
    }
  }

  Map<String, dynamic>? _tryDecode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }
}
