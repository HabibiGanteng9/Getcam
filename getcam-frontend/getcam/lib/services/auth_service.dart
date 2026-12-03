import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api.dart';
import '../models/user_model.dart';

class AuthService {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';

  /// Client pengganti untuk pengujian. `null` berarti memakai client asli.
  static http.Client? overrideClient;

  final http.Client _client;

  AuthService({http.Client? client})
      : _client = client ?? overrideClient ?? http.Client();

  Future<AuthResponse> register({
    required String username,
    required String email,
    required String password,
    String? noHp,
    String? alamat,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse(ApiConfig.authRegister),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'username': username,
          'email': email,
          'password': password,
          'no_hp': noHp,
          'alamat': alamat,
        }),
      ).timeout(const Duration(seconds: 15));

      final responseData = jsonDecode(response.body) as Map<String, dynamic>;

      // Register endpoint returns 201 with just message, no token/user.
      // User is logged in automatically by the caller after this succeeds.
      return AuthResponse.fromJson(
        responseData,
        statusCode: response.statusCode,
      );
    } on http.ClientException {
      return AuthResponse(
        message: 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    } catch (e) {
      return AuthResponse(
        message: 'Terjadi kesalahan: ${e.toString()}',
      );
    }
  }

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse(ApiConfig.authLogin),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 15));

      final responseData = jsonDecode(response.body) as Map<String, dynamic>;
      final authResponse = AuthResponse.fromJson(
        responseData,
        statusCode: response.statusCode,
      );

      if (response.statusCode == 200 && authResponse.token != null) {
        await _saveToken(authResponse.token!);
        if (authResponse.user != null) {
          await _saveUser(authResponse.user!);
        }
      }

      return authResponse;
    } on http.ClientException {
      return AuthResponse(
        message: 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    } catch (e) {
      return AuthResponse(
        message: 'Terjadi kesalahan: ${e.toString()}',
      );
    }
  }

  /// Langkah 1 lupa password: memastikan email terdaftar.
  ///
  /// Bila berhasil, `phoneHint` berisi nomor HP tersamar untuk verifikasi.
  Future<ForgotPasswordResponse> forgotPassword({
    required String email,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse(ApiConfig.authForgotPassword),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'email': email}),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      return ForgotPasswordResponse(
        message: data['message'] as String? ?? 'Terjadi kesalahan',
        phoneHint: data['no_hp_hint'] as String?,
        statusCode: response.statusCode,
      );
    } on http.ClientException {
      return const ForgotPasswordResponse(
        message: 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    } catch (e) {
      return ForgotPasswordResponse(
        message: 'Terjadi kesalahan: ${e.toString()}',
      );
    }
  }

  /// Langkah 2 lupa password: menyimpan password baru setelah email dan
  /// nomor HP terdaftar cocok.
  Future<AuthResponse> resetPassword({
    required String email,
    required String noHp,
    required String password,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse(ApiConfig.authResetPassword),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'no_hp': noHp,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      return AuthResponse.fromJson(data, statusCode: response.statusCode);
    } on http.ClientException {
      return AuthResponse(
        message: 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    } catch (e) {
      return AuthResponse(message: 'Terjadi kesalahan: ${e.toString()}');
    }
  }

  Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  /// Profil lengkap pengguna yang sedang masuk, termasuk nomor HP dan alamat.
  Future<ProfileData> getProfile() async {
    final token = await getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Sesi habis, silakan masuk kembali');
    }

    final response = await _client.get(
      Uri.parse(ApiConfig.profile),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    ).timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode == 200 && data['user'] is Map) {
      return ProfileData.fromJson(
        Map<String, dynamic>.from(data['user'] as Map),
      );
    }

    throw Exception(data['message']?.toString() ?? 'Gagal memuat profil');
  }

  /// Menyimpan perubahan nama, nomor HP, dan alamat.
  ///
  /// Bila berhasil, data sesi lokal ikut diperbarui supaya nama baru langsung
  /// tampil di seluruh aplikasi.
  Future<ProfileData> updateProfile({
    required String username,
    required String noHp,
    required String alamat,
  }) async {
    final token = await getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Sesi habis, silakan masuk kembali');
    }

    final response = await _client.put(
      Uri.parse(ApiConfig.profile),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'username': username,
        'no_hp': noHp,
        'alamat': alamat,
      }),
    ).timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode == 200 && data['user'] is Map) {
      final profile = ProfileData.fromJson(
        Map<String, dynamic>.from(data['user'] as Map),
      );
      await _saveUser(profile.toUser());
      return profile;
    }

    throw Exception(data['message']?.toString() ?? 'Gagal menyimpan profil');
  }

  Future<void> _saveUser(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<User?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString(_userKey);
    if (userData != null) {
      return User.fromJson(jsonDecode(userData) as Map<String, dynamic>);
    }
    return null;
  }

  Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }
}