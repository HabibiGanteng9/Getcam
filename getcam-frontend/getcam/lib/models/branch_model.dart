import '../utils/formatters.dart';

/// Cabang dari `GET /api/branches` (aktif saja) atau
/// `GET /api/branches/admin/all` (termasuk nonaktif).
class BranchModel {
  final int id;
  final String nama;
  final String alamat;
  final String noHp;
  final String status;

  const BranchModel({
    required this.id,
    required this.nama,
    required this.alamat,
    required this.noHp,
    this.status = 'active',
  });

  factory BranchModel.fromJson(Map<String, dynamic> json) {
    return BranchModel(
      id: Formatters.toInt(json['id_branch']),
      nama: json['nama_cabang']?.toString() ?? '-',
      alamat: json['alamat']?.toString() ?? '-',
      noHp: json['no_hp']?.toString() ?? '-',
      status: json['status']?.toString() ?? 'active',
    );
  }

  bool get aktif => status.toLowerCase() == 'active';

  /// Dipakai saat mengirim `PUT /api/branches/:id` yang mewajibkan
  /// `status` dikirim ulang.
  Map<String, dynamic> toUpdateBody({String? status}) {
    return {
      'nama_cabang': nama,
      'alamat': alamat,
      'no_hp': noHp,
      'status': status ?? this.status,
    };
  }
}
