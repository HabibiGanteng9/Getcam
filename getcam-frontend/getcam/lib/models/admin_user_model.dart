import '../utils/formatters.dart';

/// Pengguna versi admin dari `GET /api/users`.
class AdminUser {
  final int id;
  final String username;
  final String email;
  final String? noHp;
  final String? alamat;
  final String role;
  final String? createdAt;
  final int totalRental;

  const AdminUser({
    required this.id,
    required this.username,
    required this.email,
    this.noHp,
    this.alamat,
    required this.role,
    this.createdAt,
    required this.totalRental,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    return AdminUser(
      id: Formatters.toInt(json['id_user']),
      username: json['username']?.toString() ?? '-',
      email: json['email']?.toString() ?? '-',
      noHp: json['no_hp']?.toString(),
      alamat: json['alamat']?.toString(),
      role: json['role']?.toString() ?? 'customer',
      createdAt: json['created_at']?.toString(),
      totalRental: Formatters.toInt(json['total_rental']),
    );
  }

  bool get isAdmin => role.toLowerCase() == 'admin';

  /// Inisial untuk avatar.
  String get inisial =>
      username.isEmpty ? '?' : username[0].toUpperCase();
}

/// Ringkasan aktivitas penyewaan seorang pengguna.
class AdminUserSummary {
  final int totalRental;
  final double totalBelanja;
  final double totalDenda;
  final int rentalAktif;
  final int rentalSelesai;

  const AdminUserSummary({
    required this.totalRental,
    required this.totalBelanja,
    required this.totalDenda,
    required this.rentalAktif,
    required this.rentalSelesai,
  });

  factory AdminUserSummary.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const AdminUserSummary(
        totalRental: 0,
        totalBelanja: 0,
        totalDenda: 0,
        rentalAktif: 0,
        rentalSelesai: 0,
      );
    }

    return AdminUserSummary(
      totalRental: Formatters.toInt(json['total_rental']),
      totalBelanja: Formatters.toDouble(json['total_belanja']),
      totalDenda: Formatters.toDouble(json['total_denda']),
      rentalAktif: Formatters.toInt(json['rental_aktif']),
      rentalSelesai: Formatters.toInt(json['rental_selesai']),
    );
  }
}
