import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api.dart';

class BranchService {
  static const String _branchIdKey = 'selected_branch_id';
  static const String _branchNameKey = 'selected_branch_name';

  Future<List<dynamic>> getBranches() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/branches'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['data'] as List<dynamic>? ?? [];
      }
      return [];
    } catch (_) {
      // Return mock data for development
      return _getMockBranches();
    }
  }

  List<dynamic> _getMockBranches() {
    return [
      {
        'id_branch': 1,
        'nama_cabang': 'GetCam Jakarta Pusat',
        'alamat': 'Jl. Sudirman No. 123, Jakarta Pusat',
        'no_telp': '021-5550123',
        'jam_buka': '09:00',
        'jam_tutup': '21:00',
      },
      {
        'id_branch': 2,
        'nama_cabang': 'GetCam Bandung',
        'alamat': 'Jl. Asia Afrika No. 45, Bandung',
        'no_telp': '022-5550456',
        'jam_buka': '09:00',
        'jam_tutup': '21:00',
      },
      {
        'id_branch': 3,
        'nama_cabang': 'GetCam Surabaya',
        'alamat': 'Jl. Basuki Rahmat No. 78, Surabaya',
        'no_telp': '031-5550789',
        'jam_buka': '09:00',
        'jam_tutup': '20:00',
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