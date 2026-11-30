/// Kategori produk dari `GET /api/categories`.
class CategoryModel {
  final int id;
  final String nama;
  final String? deskripsi;

  const CategoryModel({
    required this.id,
    required this.nama,
    this.deskripsi,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id_category'] is num
          ? (json['id_category'] as num).toInt()
          : int.tryParse(json['id_category']?.toString() ?? '') ?? 0,
      nama: json['nama_category']?.toString() ?? '-',
      deskripsi: json['deskripsi']?.toString(),
    );
  }
}
