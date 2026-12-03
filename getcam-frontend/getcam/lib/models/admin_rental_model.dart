import '../utils/formatters.dart';
import 'rental_detail_model.dart';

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

  /// Data pembayaran dari `LEFT JOIN payments` (null bila belum ada baris).
  final String? metodePembayaran;
  final double? jumlahBayar;
  final String? statusPembayaran;
  final String? tanggalPembayaran;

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
    this.metodePembayaran,
    this.jumlahBayar,
    this.statusPembayaran,
    this.tanggalPembayaran,
  });

  factory AdminRental.fromJson(Map<String, dynamic> json) {
    final metode = json['metode_pembayaran']?.toString();
    final statusBayar = json['status_pembayaran']?.toString();

    return AdminRental(
      id: Formatters.toInt(json['id_rental']),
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
      metodePembayaran: metode,
      jumlahBayar: json['jumlah_bayar'] == null
          ? null
          : Formatters.toDouble(json['jumlah_bayar']),
      statusPembayaran: statusBayar,
      tanggalPembayaran: json['tanggal_pembayaran']?.toString(),
    );
  }

  bool get bisaDikembalikan {
    final s = status.toLowerCase();
    return s == 'paid' || s == 'active';
  }

  bool get selesai => status.toLowerCase() == 'completed';

  /// Belum ada baris pembayaran sama sekali.
  bool get belumAdaPembayaran => statusPembayaran == null;

  /// Pembayaran berhasil menurut tabel `payments`.
  bool get lunas => statusPembayaran?.toLowerCase() == 'success';

  String get labelPembayaran {
    if (belumAdaPembayaran) return 'Belum Dibayar';

    switch (statusPembayaran!.toLowerCase()) {
      case 'success':
        return 'Lunas';
      case 'pending':
        return 'Menunggu Pembayaran';
      case 'failed':
        return 'Gagal';
      default:
        return statusPembayaran!;
    }
  }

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

  /// Ringkasan pembayaran untuk ditampilkan di detail.
  RentalPayment? get pembayaran {
    if (belumAdaPembayaran) return null;

    return RentalPayment(
      id: 0,
      metode: metodePembayaran,
      jumlahBayar: jumlahBayar ?? 0,
      status: statusPembayaran!,
      tanggalPembayaran: tanggalPembayaran,
    );
  }
}
