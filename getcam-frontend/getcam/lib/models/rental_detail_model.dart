import '../services/image_url.dart';
import '../utils/formatters.dart';

/// Satu baris rincian barang pada penyewaan.
class RentalDetailItem {
  final int id;
  final int productId;
  final String namaProduct;
  final String? fotoProduct;
  final int jumlah;
  final double hargaPerHari;
  final double subtotal;

  const RentalDetailItem({
    required this.id,
    required this.productId,
    required this.namaProduct,
    this.fotoProduct,
    required this.jumlah,
    required this.hargaPerHari,
    required this.subtotal,
  });

  factory RentalDetailItem.fromJson(Map<String, dynamic> json) {
    return RentalDetailItem(
      id: Formatters.toInt(json['id_detail']),
      productId: Formatters.toInt(json['id_product']),
      namaProduct: json['nama_product']?.toString() ?? '-',
      fotoProduct: resolveImageUrl(json['foto_product']?.toString()),
      jumlah: Formatters.toInt(json['jumlah']),
      hargaPerHari: Formatters.toDouble(json['harga_per_hari']),
      subtotal: Formatters.toDouble(json['subtotal']),
    );
  }
}

/// Data pembayaran dari tabel `payments`.
///
/// `status` memakai enum backend: `pending`, `success`, atau `failed`.
class RentalPayment {
  final int id;
  final String? metode;
  final double jumlahBayar;
  final String status;
  final String? tanggalPembayaran;

  const RentalPayment({
    required this.id,
    this.metode,
    required this.jumlahBayar,
    required this.status,
    this.tanggalPembayaran,
  });

  factory RentalPayment.fromJson(Map<String, dynamic> json) {
    return RentalPayment(
      id: Formatters.toInt(json['id_payment']),
      metode: json['metode_pembayaran']?.toString(),
      jumlahBayar: Formatters.toDouble(json['jumlah_bayar']),
      status: json['status']?.toString() ?? 'pending',
      tanggalPembayaran: json['tanggal_pembayaran']?.toString(),
    );
  }

  bool get lunas => status.toLowerCase() == 'success';

  String get labelStatus {
    switch (status.toLowerCase()) {
      case 'success':
        return 'Lunas';
      case 'pending':
        return 'Menunggu Pembayaran';
      case 'failed':
        return 'Gagal';
      default:
        return status;
    }
  }
}

/// Detail lengkap satu penyewaan untuk admin dari
/// `GET /api/rentals/admin/:id`.
class AdminRentalDetail {
  final List<RentalDetailItem> items;
  final RentalPayment? payment;

  const AdminRentalDetail({required this.items, this.payment});

  factory AdminRentalDetail.fromJson(Map<String, dynamic> json) {
    final rawItems = json['details'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(RentalDetailItem.fromJson)
            .toList()
        : <RentalDetailItem>[];

    final rawPayment = json['payment'];

    return AdminRentalDetail(
      items: items,
      payment: rawPayment is Map<String, dynamic>
          ? RentalPayment.fromJson(rawPayment)
          : null,
    );
  }

  int get totalUnit => items.fold(0, (total, item) => total + item.jumlah);
}
