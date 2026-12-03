import '../config/api.dart';

/// Mengubah nilai `foto_product` dari database menjadi URL yang bisa dipakai
/// `Image.network`.
///
/// Database bisa berisi dua bentuk:
/// - URL penuh dari Cloudinary, mis. `https://res.cloudinary.com/...`
/// - path relatif ke host backend, mis. `/uploads/products/93.png`
///
/// Path relatif perlu ditempeli origin backend (tanpa akhiran `/api`).
String? resolveImageUrl(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;

  final value = raw.trim();

  if (value.startsWith('http://') || value.startsWith('https://')) {
    return value;
  }

  final origin = ApiConfig.baseUrl.replaceFirst(RegExp(r'/api/?$'), '');

  return value.startsWith('/') ? '$origin$value' : '$origin/$value';
}
