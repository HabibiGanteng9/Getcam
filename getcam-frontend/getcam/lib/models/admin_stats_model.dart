import 'admin_product_model.dart';
import 'admin_rental_model.dart';
import 'admin_user_model.dart';

/// Statistik dashboard yang dihitung di sisi klien.
///
/// Backend belum punya endpoint statistik, jadi seluruh angka di sini
/// diturunkan dari data nyata: seluruh produk, seluruh penyewaan, dan daftar
/// pengguna.
class AdminStats {
  final int totalProduk;
  final int totalProdukAktif;
  final int totalTransaksi;
  final double totalPendapatan;
  final double totalDenda;
  final int totalPengguna;
  final int totalAdmin;
  final Map<String, int> rentalPerStatus;
  final List<AdminRental> rentalTerbaru;

  const AdminStats({
    required this.totalProduk,
    required this.totalProdukAktif,
    required this.totalTransaksi,
    required this.totalPendapatan,
    required this.totalDenda,
    this.totalPengguna = 0,
    this.totalAdmin = 0,
    required this.rentalPerStatus,
    required this.rentalTerbaru,
  });

  int statusCount(String status) => rentalPerStatus[status] ?? 0;

  int get rentalAktif => statusCount('paid') + statusCount('active');

  int get rentalSelesai => statusCount('completed');

  /// Penyewaan yang belum dibayar.
  int get rentalMenunggu => statusCount('pending');

  /// Penyewaan yang pembayarannya sudah tercatat `success`.
  int get rentalLunas =>
      rentalTerbaru.where((rental) => rental.lunas).length;

  factory AdminStats.from({
    required List<AdminProduct> products,
    required List<AdminRental> rentals,
    List<AdminUser> users = const [],
    int recentLimit = 5,
  }) {
    final perStatus = <String, int>{};
    double pendapatan = 0;
    double denda = 0;

    for (final rental in rentals) {
      final key = rental.status.toLowerCase();
      perStatus[key] = (perStatus[key] ?? 0) + 1;

      // `pending` belum dibayar dan `cancelled` tidak menghasilkan uang,
      // jadi keduanya tidak dihitung sebagai pendapatan.
      if (key != 'pending' && key != 'cancelled') {
        pendapatan += rental.totalHarga;
      }
      denda += rental.denda;
    }

    final terbaru = [...rentals]
      ..sort((a, b) {
        final aDate = DateTime.tryParse(a.createdAt ?? '');
        final bDate = DateTime.tryParse(b.createdAt ?? '');
        if (aDate == null || bDate == null) return 0;
        return bDate.compareTo(aDate);
      });

    return AdminStats(
      totalProduk: products.length,
      totalProdukAktif: products.where((p) => p.aktif).length,
      totalTransaksi: rentals.length,
      totalPendapatan: pendapatan,
      totalDenda: denda,
      totalPengguna: users.length,
      totalAdmin: users.where((user) => user.isAdmin).length,
      rentalPerStatus: perStatus,
      rentalTerbaru: terbaru.take(recentLimit).toList(),
    );
  }
}
