import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api.dart';

class BranchService {
  static const String _branchIdKey = 'selected_branch_id';
  static const String _branchNameKey = 'selected_branch_name';
  static const String _tokenKey = 'auth_token';

  Future<List<dynamic>> getBranches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_tokenKey);

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/branches'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final branches = data['branches'] ?? data['data'];
        if (branches is List) return branches;
      }
      return _defaultBranches();
    } catch (e) {
      return _defaultBranches();
    }
  }

  List<dynamic> _defaultBranches() {
    return [
      {
        'id_branch': 1,
        'nama_cabang': 'GetCam Jakarta',
        'alamat': 'Jl. Sudirman No. 1, Jakarta Pusat',
        'no_telp': '021-5551234',
        'jam_buka': '08:00',
        'jam_tutup': '21:00',
      },
      {
        'id_branch': 2,
        'nama_cabang': 'GetCam Bandung',
        'alamat': 'Jl. Braga No. 45, Bandung',
        'no_telp': '022-5555678',
        'jam_buka': '08:00',
        'jam_tutup': '21:00',
      },
      {
        'id_branch': 3,
        'nama_cabang': 'GetCam Surabaya',
        'alamat': 'Jl. Tunjungan No. 20, Surabaya',
        'no_telp': '031-5559012',
        'jam_buka': '08:00',
        'jam_tutup': '21:00',
      },
      {
        'id_branch': 4,
        'nama_cabang': 'GetCam Bali',
        'alamat': 'Jl. Sunset Road No. 10, Kuta, Bali',
        'no_telp': '0361-5550101',
        'jam_buka': '08:00',
        'jam_tutup': '22:00',
      },
    ];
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