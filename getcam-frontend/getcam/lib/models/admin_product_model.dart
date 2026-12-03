import '../services/image_url.dart';
import '../utils/formatters.dart';
import 'branch_stock_model.dart';

/// Produk versi admin.
///
/// Dua sumber data:
/// - `GET /api/products/admin/all` — seluruh produk lintas cabang sekaligus
///   (termasuk yang nonaktif dan yang belum punya stok). Stok sudah diagregasi
///   oleh backend.
/// - `GET /api/branches/:id/products` — rincian stok per cabang, dipakai di
///   layar stok cabang.
class AdminProduct {
  final int id;
  final String nama;
  final String? deskripsi;
  final double hargaSewa;
  final String? fotoProduct;
  final int categoryId;
  final String categoryName;
  final String status;

  /// `branchId` -> stok cabang tersebut. Kosong bila data berasal dari
  /// endpoint agregat global.
  final Map<int, BranchStock> stocks;

  /// Stok & jumlah cabang hasil agregasi backend. `null` bila data berasal
  /// dari rincian per cabang (dihitung dari [stocks]).
  final int? stokAgregat;
  final int? jumlahCabangAgregat;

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
    this.stokAgregat,
    this.jumlahCabangAgregat,
  });

  bool get aktif => status.toLowerCase() == 'active';

  int get totalStok =>
      stokAgregat ?? stocks.values.fold(0, (total, s) => total + s.stok);

  int get jumlahCabang => jumlahCabangAgregat ?? stocks.length;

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
      idStock: Formatters.toInt(row['id_stock']),
      branchId: branchId,
      branchName: branchName,
      stok: Formatters.toInt(row['stok']),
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
      stokAgregat: stocks != null ? null : stokAgregat,
      jumlahCabangAgregat: stocks != null ? null : jumlahCabangAgregat,
    );
  }

  /// Dari `GET /api/products/admin/all`.
  factory AdminProduct.fromAdminJson(Map<String, dynamic> json) {
    return AdminProduct(
      id: Formatters.toInt(json['id_product']),
      nama: json['nama_product']?.toString() ?? '-',
      deskripsi: json['deskripsi']?.toString(),
      hargaSewa: Formatters.toDouble(json['harga_sewa']),
      fotoProduct: resolveImageUrl(json['foto_product']?.toString()),
      categoryId: Formatters.toInt(json['id_category']),
      categoryName: json['nama_category']?.toString() ?? 'Lainnya',
      status: json['status']?.toString() ?? 'active',
      stocks: const {},
      stokAgregat: Formatters.toInt(json['total_stok']),
      jumlahCabangAgregat: Formatters.toInt(json['jumlah_cabang']),
    );
  }

  /// Dari satu baris `GET /api/branches/:id/products`.
  factory AdminProduct.fromBranchRow(
    Map<String, dynamic> row, {
    required int branchId,
    required String branchName,
  }) {
    return AdminProduct(
      id: Formatters.toInt(row['id_product']),
      nama: row['nama_product']?.toString() ?? '-',
      deskripsi: row['deskripsi']?.toString(),
      hargaSewa: Formatters.toDouble(row['harga_sewa']),
      fotoProduct: resolveImageUrl(row['foto_product']?.toString()),
      categoryId: Formatters.toInt(row['id_category']),
      categoryName: row['nama_category']?.toString() ?? 'Lainnya',
      status: row['status']?.toString() ?? 'active',
      stocks: {
        branchId: BranchStock(
          idStock: Formatters.toInt(row['id_stock']),
          branchId: branchId,
          branchName: branchName,
          stok: Formatters.toInt(row['stok']),
        ),
      },
    );
  }
}
