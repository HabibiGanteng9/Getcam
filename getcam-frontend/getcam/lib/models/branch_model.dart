/// Cabang dari `GET /api/branches`.
///
/// Catatan: endpoint ini hanya mengembalikan cabang berstatus `active`.
class BranchModel {
  final int id;
  final String nama;
  final String alamat;
  final String noHp;

  const BranchModel({
    required this.id,
    required this.nama,
    required this.alamat,
    required this.noHp,
  });

  factory BranchModel.fromJson(Map<String, dynamic> json) {
    return BranchModel(
      id: json['id_branch'] is num
          ? (json['id_branch'] as num).toInt()
          : int.tryParse(json['id_branch']?.toString() ?? '') ?? 0,
      nama: json['nama_cabang']?.toString() ?? '-',
      alamat: json['alamat']?.toString() ?? '-',
      noHp: json['no_hp']?.toString() ?? '-',
    );
  }

  /// Dipakai saat mengirim `PUT /api/branches/:id` yang mewajibkan
  /// `status` dikirim ulang.
  Map<String, dynamic> toUpdateBody({String status = 'active'}) {
    return {
      'nama_cabang': nama,
      'alamat': alamat,
      'no_hp': noHp,
      'status': status,
    };
  }
}
