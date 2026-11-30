import 'branch_stock_model.dart';

/// Produk versi admin: menggabungkan data produk dari seluruh cabang.
///
/// Backend tidak punya endpoint daftar produk global. Satu-satunya sumber
/// adalah `GET /api/branches/:id/products` per cabang, sehingga model ini
/// menyimpan stok per cabang dan menurunkannya menjadi total.
class AdminProduct {
  final int id;
  final String nama;
  final String? deskripsi;
  final double hargaSewa;
  final String? fotoProduct;
  final int categoryId;
  final String categoryName;
  final String status;

  /// `branchId` -> stok cabang tersebut.
  final Map<int, BranchStock> stocks;

  const AdminProduct({
    required this.id,
    required this.nama,
    this.deskripsi,
    required this.hargaSewa,
    this.fotoProduct,
    required this.categoryId,
    required this.categoryName,
    required this.status,
    required this.stocks,
  });

  bool get aktif => status.toLowerCase() == 'active';

  int get totalStok => stocks.values.fold(0, (total, s) => total + s.stok);

  int get jumlahCabang => stocks.length;

  List<BranchStock> get daftarStok {
    final list = stocks.values.toList()
      ..sort((a, b) => a.branchName.compareTo(b.branchName));
    return list;
  }

  /// Menggabungkan satu baris produk cabang ke dalam produk yang sudah ada.
  AdminProduct mergeBranchRow(
    Map<String, dynamic> row, {
    required int branchId,
    required String branchName,
  }) {
    final merged = Map<int, BranchStock>.from(stocks);
    merged[branchId] = BranchStock(
      idStock: _toInt(row['id_stock']),
      branchId: branchId,
      branchName: branchName,
      stok: _toInt(row['stok']),
    );

    return copyWith(stocks: merged);
  }

  AdminProduct copyWith({
    String? nama,
    String? deskripsi,
    double? hargaSewa,
    String? fotoProduct,
    int? categoryId,
    String? categoryName,
    String? status,
    Map<int, BranchStock>? stocks,
  }) {
    return AdminProduct(
      id: id,
      nama: nama ?? this.nama,
      deskripsi: deskripsi ?? this.deskripsi,
      hargaSewa: hargaSewa ?? this.hargaSewa,
      fotoProduct: fotoProduct ?? this.fotoProduct,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      status: status ?? this.status,
      stocks: stocks ?? this.stocks,
    );
  }

  factory AdminProduct.fromBranchRow(
    Map<String, dynamic> row, {
    required int branchId,
    required String branchName,
  }) {
    return AdminProduct(
      id: _toInt(row['id_product']),
      nama: row['nama_product']?.toString() ?? '-',
      deskripsi: row['deskripsi']?.toString(),
      hargaSewa: _toDouble(row['harga_sewa']),
      fotoProduct: row['foto_product']?.toString(),
      categoryId: _toInt(row['id_category']),
      categoryName: row['nama_category']?.toString() ?? 'Lainnya',
      status: row['status']?.toString() ?? 'active',
      stocks: {
        branchId: BranchStock(
          idStock: _toInt(row['id_stock']),
          branchId: branchId,
          branchName: branchName,
          stok: _toInt(row['stok']),
        ),
      },
    );
  }

  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim()) ?? 0;
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim()) ?? 0;
  }
}
