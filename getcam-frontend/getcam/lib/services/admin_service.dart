import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api.dart';
import '../models/admin_product_model.dart';
import '../models/admin_rental_model.dart';
import '../models/branch_model.dart';
import '../models/category_model.dart';
import '../models/branch_stock_model.dart';

/// Kesalahan API yang sudah diterjemahkan dari `message` backend.
class AdminApiException implements Exception {
  final String message;
  final int? statusCode;

  const AdminApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Satu pintu akses endpoint yang dipakai dashboard admin.
///
/// Semua endpoint yang dipakai di sini sudah tersedia di backend dan
/// dilindungi `authMiddleware` / `adminMiddleware`.
class AdminService {
  static const String _tokenKey = 'auth_token';

  /// Client pengganti untuk pengujian. `null` berarti memakai client asli.
  static http.Client? overrideClient;

  /// Client HTTP yang bisa diganti saat pengujian.
  final http.Client _client;

  AdminService({http.Client? client})
      : _client = client ?? overrideClient ?? http.Client();

  Future<Map<String, String>> _headers({bool json = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);

    return {
      if (json) 'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  // ==================== KATEGORI ====================

  Future<List<CategoryModel>> getCategories() async {
    final response = await _client
        .get(Uri.parse('${ApiConfig.baseUrl}/categories'),
            headers: await _headers())
        .timeout(const Duration(seconds: 15));

    final data = _decode(response);
    _ensureSuccess(response, data, 'Gagal memuat kategori');

    final list = data?['categories'];
    if (list is! List) return [];

    return list
        .whereType<Map<String, dynamic>>()
        .map(CategoryModel.fromJson)
        .toList();
  }

  // ==================== CABANG ====================

  Future<List<BranchModel>> getBranches() async {
    final response = await _client
        .get(Uri.parse('${ApiConfig.baseUrl}/branches'),
            headers: await _headers())
        .timeout(const Duration(seconds: 15));

    final data = _decode(response);
    _ensureSuccess(response, data, 'Gagal memuat cabang');

    final list = data?['branches'];
    if (list is! List) return [];

    return list
        .whereType<Map<String, dynamic>>()
        .map(BranchModel.fromJson)
        .toList();
  }

  Future<void> createBranch({
    required String nama,
    required String alamat,
    required String noHp,
  }) async {
    final response = await _client
        .post(
          Uri.parse('${ApiConfig.baseUrl}/branches'),
          headers: await _headers(json: true),
          body: jsonEncode({
            'nama_cabang': nama,
            'alamat': alamat,
            'no_hp': noHp,
          }),
        )
        .timeout(const Duration(seconds: 15));

    _ensureSuccess(response, _decode(response), 'Gagal menambah cabang');
  }

  Future<void> updateBranch({
    required int id,
    required String nama,
    required String alamat,
    required String noHp,
    String status = 'active',
  }) async {
    final response = await _client
        .put(
          Uri.parse('${ApiConfig.baseUrl}/branches/$id'),
          headers: await _headers(json: true),
          body: jsonEncode({
            'nama_cabang': nama,
            'alamat': alamat,
            'no_hp': noHp,
            'status': status,
          }),
        )
        .timeout(const Duration(seconds: 15));

    _ensureSuccess(response, _decode(response), 'Gagal memperbarui cabang');
  }

  /// Menonaktifkan cabang.
  ///
  /// PERINGATAN: backend mengubah `status` menjadi `inactive`, sedangkan
  /// `GET /branches` hanya mengembalikan cabang aktif. Artinya cabang akan
  /// hilang dari daftar dan tidak bisa diaktifkan lagi dari aplikasi.
  Future<void> deactivateBranch(int id) async {
    final response = await _client
        .delete(
          Uri.parse('${ApiConfig.baseUrl}/branches/$id'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 15));

    _ensureSuccess(response, _decode(response), 'Gagal menonaktifkan cabang');
  }

  // ==================== PRODUK ====================

  /// Produk di satu cabang, termasuk yang berstatus `inactive`.
  Future<List<Map<String, dynamic>>> getBranchProducts(int branchId) async {
    final response = await _client
        .get(Uri.parse('${ApiConfig.baseUrl}/branches/$branchId/products'),
            headers: await _headers())
        .timeout(const Duration(seconds: 20));

    final data = _decode(response);
    _ensureSuccess(response, data, 'Gagal memuat produk cabang');

    final list = data?['products'];
    if (list is! List) return [];

    return list.whereType<Map<String, dynamic>>().toList();
  }

  /// Menggabungkan produk dari seluruh cabang menjadi daftar produk unik.
  ///
  /// Catatan: produk yang tidak punya baris `product_stocks` di cabang mana
  /// pun tidak akan muncul di sini, karena tidak ada endpoint daftar produk
  /// global di backend.
  Future<List<AdminProduct>> getAllProducts() async {
    final branches = await getBranches();

    // Ambil produk semua cabang secara paralel; sebelumnya berurutan
    // sehingga butuh satu round-trip per cabang.
    final perBranch = await Future.wait(
      branches.map((branch) async {
        final rows = await getBranchProducts(branch.id);
        return MapEntry(branch, rows);
      }),
    );

    final byId = <int, AdminProduct>{};

    for (final entry in perBranch) {
      final branch = entry.key;

      for (final row in entry.value) {
        final parsed = AdminProduct.fromBranchRow(
          row,
          branchId: branch.id,
          branchName: branch.nama,
        );

        final existing = byId[parsed.id];

        byId[parsed.id] = existing == null
            ? parsed
            : existing.mergeBranchRow(
                row,
                branchId: branch.id,
                branchName: branch.nama,
              );
      }
    }

    final products = byId.values.toList()
      ..sort((a, b) => a.nama.compareTo(b.nama));

    return products;
  }

  Future<int> createProduct({
    required int categoryId,
    required String nama,
    String? deskripsi,
    required double hargaSewa,
    String? fotoProduct,
  }) async {
    final response = await _client
        .post(
          Uri.parse('${ApiConfig.baseUrl}/products'),
          headers: await _headers(json: true),
          body: jsonEncode({
            'category_id': categoryId,
            'nama_product': nama,
            'deskripsi': deskripsi,
            'harga_sewa': hargaSewa,
            'foto_product': fotoProduct,
          }),
        )
        .timeout(const Duration(seconds: 20));

    final data = _decode(response);
    _ensureSuccess(response, data, 'Gagal menambah produk');

    final id = data?['id_product'];
    if (id is num) return id.toInt();
    return int.tryParse(id?.toString() ?? '') ?? 0;
  }

  /// `PUT /products/:id` mewajibkan semua field terisi. `foto_product`
  /// wajib dikirim ulang, kalau tidak backend akan mengosongkannya.
  Future<void> updateProduct({
    required int id,
    required int categoryId,
    required String nama,
    String? deskripsi,
    required double hargaSewa,
    String? fotoProduct,
    required String status,
  }) async {
    final response = await _client
        .put(
          Uri.parse('${ApiConfig.baseUrl}/products/$id'),
          headers: await _headers(json: true),
          body: jsonEncode({
            'category_id': categoryId,
            'nama_product': nama,
            'deskripsi': deskripsi,
            'harga_sewa': hargaSewa,
            'foto_product': fotoProduct,
            'status': status,
          }),
        )
        .timeout(const Duration(seconds: 20));

    _ensureSuccess(response, _decode(response), 'Gagal memperbarui produk');
  }

  Future<void> deleteProduct(int id) async {
    final response = await _client
        .delete(
          Uri.parse('${ApiConfig.baseUrl}/products/$id'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 15));

    _ensureSuccess(response, _decode(response), 'Gagal menghapus produk');
  }

  /// Mengunggah foto produk ke Cloudinary lewat backend.
  /// Mengembalikan URL `foto_product`.
  Future<String> uploadProductImage({
    required List<int> bytes,
    required String filename,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/products/upload-image'),
    );

    request.headers.addAll(await _headers());
    request.files.add(
      http.MultipartFile.fromBytes('foto', bytes, filename: filename),
    );

    final streamed = await _client.send(request).timeout(
          const Duration(seconds: 60),
        );
    final response = await http.Response.fromStream(streamed);

    final data = _decode(response);
    _ensureSuccess(response, data, 'Gagal mengunggah foto produk');

    final url = data?['foto_product']?.toString();
    if (url == null || url.isEmpty) {
      throw const AdminApiException('URL foto tidak diterima dari server');
    }

    return url;
  }

  // ==================== STOK ====================

  Future<List<BranchStock>> getStocks({int? branchId}) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/stocks').replace(
      queryParameters: branchId == null ? null : {'branch_id': '$branchId'},
    );

    final response = await _client
        .get(uri, headers: await _headers())
        .timeout(const Duration(seconds: 20));

    final data = _decode(response);
    _ensureSuccess(response, data, 'Gagal memuat stok');

    final list = data?['stocks'];
    if (list is! List) return [];

    return list.whereType<Map<String, dynamic>>().map((row) {
      return BranchStock(
        idStock: _toInt(row['id_stock']),
        branchId: _toInt(row['id_branch']),
        branchName: row['nama_cabang']?.toString() ?? '-',
        stok: _toInt(row['stok']),
      );
    }).toList();
  }

  Future<void> updateStock({required int idStock, required int stok}) async {
    final response = await _client
        .put(
          Uri.parse('${ApiConfig.baseUrl}/stocks/$idStock'),
          headers: await _headers(json: true),
          body: jsonEncode({'stok': stok}),
        )
        .timeout(const Duration(seconds: 15));

    _ensureSuccess(response, _decode(response), 'Gagal memperbarui stok');
  }

  /// Menambahkan produk ke cabang (membuat baris `product_stocks` baru).
  Future<void> addProductToBranch({
    required int branchId,
    required int productId,
    required int stok,
  }) async {
    final response = await _client
        .post(
          Uri.parse('${ApiConfig.baseUrl}/branches/$branchId/products'),
          headers: await _headers(json: true),
          body: jsonEncode({'product_id': productId, 'stok': stok}),
        )
        .timeout(const Duration(seconds: 15));

    _ensureSuccess(
      response,
      _decode(response),
      'Gagal menambahkan produk ke cabang',
    );
  }

  Future<void> deleteStock(int idStock) async {
    final response = await _client
        .delete(
          Uri.parse('${ApiConfig.baseUrl}/stocks/$idStock'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 15));

    _ensureSuccess(response, _decode(response), 'Gagal menghapus stok');
  }

  // ==================== PENYEWAAN ====================

  Future<List<AdminRental>> getAllRentals() async {
    final response = await _client
        .get(Uri.parse('${ApiConfig.baseUrl}/rentals/admin/all'),
            headers: await _headers())
        .timeout(const Duration(seconds: 20));

    final data = _decode(response);
    _ensureSuccess(response, data, 'Gagal memuat data penyewaan');

    final list = data?['rentals'];
    if (list is! List) return [];

    return list
        .whereType<Map<String, dynamic>>()
        .map(AdminRental.fromJson)
        .toList();
  }

  /// Memproses pengembalian barang. Denda dihitung oleh backend.
  /// Mengembalikan objek `rental` dari respons.
  Future<Map<String, dynamic>> returnRental(int id) async {
    final response = await _client
        .put(
          Uri.parse('${ApiConfig.baseUrl}/rentals/$id/return'),
          headers: await _headers(json: true),
          body: jsonEncode({}),
        )
        .timeout(const Duration(seconds: 20));

    final data = _decode(response);
    _ensureSuccess(response, data, 'Gagal memproses pengembalian');

    final rental = data?['rental'];
    if (rental is Map<String, dynamic>) return rental;
    return const {};
  }

  // ==================== HELPER ====================

  Map<String, dynamic>? _decode(http.Response response) {
    if (response.body.isEmpty) return null;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // Respons bukan JSON (mis. halaman error HTML).
    }
    return null;
  }

  void _ensureSuccess(
    http.Response response,
    Map<String, dynamic>? data,
    String fallback,
  ) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;

    final message = data?['message']?.toString();

    if (response.statusCode == 401) {
      throw const AdminApiException(
        'Sesi habis, silakan login kembali sebagai admin',
        statusCode: 401,
      );
    }

    if (response.statusCode == 403) {
      throw const AdminApiException(
        'Akses ditolak. Halaman ini khusus admin.',
        statusCode: 403,
      );
    }

    throw AdminApiException(
      message ?? '$fallback (${response.statusCode})',
      statusCode: response.statusCode,
    );
  }

  int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim()) ?? 0;
  }
}
