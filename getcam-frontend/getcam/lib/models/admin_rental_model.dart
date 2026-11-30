import '../utils/formatters.dart';

/// Penyewaan versi admin dari `GET /api/rentals/admin/all`.
class AdminRental {
  final int id;
  final String username;
  final String email;
  final String namaCabang;
  final String? tanggalMulai;
  final String? tanggalSelesai;
  final String? tanggalPengembalian;
  final double totalHarga;
  final double denda;
  final String status;
  final String? createdAt;

  const AdminRental({
    required this.id,
    required this.username,
    required this.email,
    required this.namaCabang,
    this.tanggalMulai,
    this.tanggalSelesai,
    this.tanggalPengembalian,
    required this.totalHarga,
    required this.denda,
    required this.status,
    this.createdAt,
  });

  factory AdminRental.fromJson(Map<String, dynamic> json) {
    return AdminRental(
      id: json['id_rental'] is num
          ? (json['id_rental'] as num).toInt()
          : int.tryParse(json['id_rental']?.toString() ?? '') ?? 0,
      username: json['username']?.toString() ?? '-',
      email: json['email']?.toString() ?? '-',
      namaCabang: json['nama_cabang']?.toString() ?? '-',
      tanggalMulai: json['tanggal_mulai']?.toString(),
      tanggalSelesai: json['tanggal_selesai']?.toString(),
      tanggalPengembalian: json['tanggal_pengembalian']?.toString(),
      totalHarga: Formatters.toDouble(json['total_harga']),
      denda: Formatters.toDouble(json['denda']),
      status: json['status']?.toString() ?? '-',
      createdAt: json['created_at']?.toString(),
    );
  }

  bool get bisaDikembalikan {
    final s = status.toLowerCase();
    return s == 'paid' || s == 'active';
  }

  bool get selesai => status.toLowerCase() == 'completed';

  /// Keterlambatan berjalan (belum dikembalikan) dihitung terhadap hari ini.
  int get hariTerlambat {
    if (selesai || tanggalPengembalian != null) return 0;
    return Formatters.hariTerlambat(tanggalSelesai);
  }

  bool get terlambat => hariTerlambat > 0;

  int get jumlahHari {
    final mulai = DateTime.tryParse(tanggalMulai ?? '');
    final akhir = DateTime.tryParse(tanggalSelesai ?? '');
    if (mulai == null || akhir == null) return 0;
    return Formatters.durasiHari(mulai.toLocal(), akhir.toLocal());
  }
}
