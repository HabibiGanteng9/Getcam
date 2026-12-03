import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api.dart';

/// Akses daftar cabang aktif dan cabang yang sedang dipilih pengguna.
///
/// Tidak ada data cadangan di sini: bila backend gagal, pemanggil menerima
/// error dan menampilkan keadaan gagal — lebih baik daripada menampilkan
/// cabang yang tidak benar-benar ada.
class BranchService {
  static const String _branchIdKey = 'selected_branch_id';
  static const String _branchNameKey = 'selected_branch_name';
  static const String _tokenKey = 'auth_token';

  /// Client pengganti untuk pengujian. `null` berarti memakai client asli.
  static http.Client? overrideClient;

  final http.Client _client;

  BranchService({http.Client? client})
      : _client = client ?? overrideClient ?? http.Client();

  Future<List<dynamic>> getBranches() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);

    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/branches'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
    ).timeout(const Duration(seconds: 10));

    Map<String, dynamic>? data;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      final branches = data?['branches'];
      if (branches is List) return branches;
      return const [];
    }

    throw Exception(
      data?['message']?.toString() ?? 'Gagal memuat daftar cabang',
    );
  }

  Future<void> saveSelectedBranch(String branchId, String branchName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_branchIdKey, branchId);
    await prefs.setString(_branchNameKey, branchName);
  }

  Future<String?> getSelectedBranchId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_branchIdKey);
  }

  Future<String?> getSelectedBranchName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_branchNameKey);
  }

  Future<void> clearSelectedBranch() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_branchIdKey);
    await prefs.remove(_branchNameKey);
  }
}
