import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../utils/formatters.dart';

/// Label status berwarna, dipakai di daftar produk, cabang, dan penyewaan.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
  });

  /// Badge untuk status rental (`pending`, `paid`, `active`, ...).
  factory StatusBadge.rental(String status) {
    return StatusBadge(
      label: Formatters.statusRental(status),
      color: Formatters.statusRentalColor(status),
    );
  }

  /// Badge untuk status `active` / `inactive`.
  factory StatusBadge.aktif(String? status) {
    return StatusBadge(
      label: Formatters.statusAktif(status),
      color: Formatters.statusAktifColor(status),
    );
  }

  /// Badge untuk status pembayaran (`success`, `pending`, `failed`).
  factory StatusBadge.pembayaran(String? status) {
    return StatusBadge(
      label: Formatters.statusPembayaran(status),
      color: Formatters.statusPembayaranColor(status),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusBadge),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
