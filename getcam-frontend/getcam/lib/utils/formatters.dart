import 'package:flutter/material.dart';

import '../config/theme.dart';

/// Helper format dan label yang dipakai bersama oleh layar customer maupun admin.
///
/// Semua fungsi di sini murni (tanpa state) agar mudah diuji.
class Formatters {
  Formatters._();

  /// Mengubah nilai apa pun (num, string desimal dari MySQL) menjadi int rupiah.
  static int toInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.round();

    final text = value.toString().trim();
    if (text.isEmpty) return 0;

    final decimalValue = double.tryParse(text);
    if (decimalValue != null) return decimalValue.round();

    final cleaned = text.replaceAll(RegExp(r'[^0-9-]'), '');
    return int.tryParse(cleaned) ?? 0;
  }

  static double toDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();

    final text = value.toString().trim();
    if (text.isEmpty) return 0;

    return double.tryParse(text) ?? 0;
  }

  /// `1500000` -> `Rp 1.500.000`
  static String rupiah(dynamic value) {
    final amount = toInt(value);
    final negative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    return '${negative ? '-' : ''}Rp $buffer';
  }

  /// `2026-11-29T17:00:00.000Z` -> `30/11/2026`
  ///
  /// Backend mengirim kolom DATE sebagai tengah malam waktu lokal yang
  /// diserialisasi ke UTC, sehingga wajib `toLocal()` sebelum diformat.
  static String tanggal(dynamic value) {
    final date = _parse(value);
    if (date == null) return '-';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  /// `2026-11-29T17:00:00.000Z` -> `30 Nov 2026`
  static String tanggalSingkat(dynamic value) {
    final date = _parse(value);
    if (date == null) return '-';

    return '${date.day} ${_bulanSingkat[date.month - 1]} ${date.year}';
  }

  /// `2026-11-29T17:00:00.000Z` -> `30 Nov 2026 20:30`
  static String tanggalWaktu(dynamic value) {
    final date = _parse(value);
    if (date == null) return '-';

    return '${tanggalSingkat(date)} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  /// Format yang diterima backend: `YYYY-MM-DD`.
  static String tanggalApi(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  /// Jumlah hari inklusif, sama seperti perhitungan backend
  /// (`selesai - mulai + 1`).
  static int durasiHari(DateTime mulai, DateTime selesai) {
    final a = DateTime(mulai.year, mulai.month, mulai.day);
    final b = DateTime(selesai.year, selesai.month, selesai.day);
    return b.difference(a).inDays + 1;
  }

  /// Hari keterlambatan terhadap hari ini. 0 bila belum lewat tenggat.
  static int hariTerlambat(dynamic tanggalSelesai, {DateTime? sekarang}) {
    final selesai = _parse(tanggalSelesai);
    if (selesai == null) return 0;

    final now = sekarang ?? DateTime.now();
    final tenggat = DateTime(selesai.year, selesai.month, selesai.day);
    final today = DateTime(now.year, now.month, now.day);

    final selisih = today.difference(tenggat).inDays;
    return selisih > 0 ? selisih : 0;
  }

  static DateTime? _parse(dynamic value) {
    if (value == null) return null;

    final text = value.toString().trim();
    if (text.isEmpty || text == 'null') return null;

    final parsed = DateTime.tryParse(text);
    return parsed?.toLocal();
  }

  static const List<String> _bulanSingkat = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  // ==================== STATUS RENTAL ====================

  static String statusRental(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'pending':
        return 'Menunggu Pembayaran';
      case 'paid':
        return 'Dibayar';
      case 'active':
        return 'Sedang Disewa';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return status == null || status.isEmpty ? '-' : status;
    }
  }

  static Color statusRentalColor(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'pending':
        return const Color(0xFFF59E0B);
      case 'paid':
        return const Color(0xFF2563EB);
      case 'active':
        return const Color(0xFF0891B2);
      case 'completed':
        return AppTheme.successGreen;
      case 'cancelled':
        return AppTheme.errorRed;
      default:
        return AppTheme.greyDark;
    }
  }

  /// Urutan tampilan filter status rental.
  static const List<String> statusRentalOptions = [
    'pending',
    'paid',
    'active',
    'completed',
    'cancelled',
  ];

  // ==================== STATUS PRODUK / CABANG ====================

  static String statusAktif(String? status) {
    return (status ?? '').toLowerCase() == 'active' ? 'Aktif' : 'Nonaktif';
  }

  static Color statusAktifColor(String? status) {
    return (status ?? '').toLowerCase() == 'active'
        ? AppTheme.successGreen
        : AppTheme.greyDark;
  }

  // ==================== STATUS PEMBAYARAN ====================

  /// Status tabel `payments`: `pending`, `success`, `failed`.
  static String statusPembayaran(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'success':
        return 'Lunas';
      case 'pending':
        return 'Menunggu Pembayaran';
      case 'failed':
        return 'Gagal';
      default:
        return status == null || status.isEmpty ? 'Belum Dibayar' : status;
    }
  }

  static Color statusPembayaranColor(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'success':
        return AppTheme.successGreen;
      case 'pending':
        return const Color(0xFFF59E0B);
      case 'failed':
        return AppTheme.errorRed;
      default:
        return AppTheme.greyDark;
    }
  }
}
