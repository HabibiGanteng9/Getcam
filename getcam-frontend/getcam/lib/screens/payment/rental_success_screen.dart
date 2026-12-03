import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../rentals/rental_detail_screen.dart';

/// Layar penutup setelah pembayaran berhasil.
///
/// Menggantikan dialog "Pembayaran Berhasil" lama agar pengguna punya satu
/// tempat jelas untuk melihat nomor penyewaan dan langkah berikutnya.
class RentalSuccessScreen extends StatelessWidget {
  final int rentalId;
  final double totalHarga;

  const RentalSuccessScreen({
    super.key,
    required this.rentalId,
    required this.totalHarga,
  });

  void _backToHome(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _openDetail(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => RentalDetailScreen(rentalId: rentalId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          children: [
            Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(
                  color: AppTheme.successSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 42,
                  color: AppTheme.successGreen,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Sewa berhasil',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Penyewaan Anda sudah dibayar. Ambil barang di cabang sesuai '
              'tanggal sewa dan kembalikan tepat waktu agar tidak kena denda.',
              textAlign: TextAlign.center,
              style: AppTheme.body,
            ),
            const SizedBox(height: 24),
            AppCard(
              child: Column(
                children: [
                  AppInfoRow(
                    label: 'Nomor penyewaan',
                    value: '#$rentalId',
                    strong: true,
                  ),
                  const Divider(height: 17, color: AppTheme.line),
                  AppInfoRow(
                    label: 'Total dibayar',
                    value: Formatters.rupiah(totalHarga),
                    strong: true,
                    valueColor: AppTheme.accentStrong,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            AppButton(
              label: 'Lihat Detail Sewa',
              onPressed: () => _openDetail(context),
            ),
            const SizedBox(height: 10),
            AppButton.secondary(
              label: 'Kembali ke Beranda',
              onPressed: () => _backToHome(context),
            ),
          ],
        ),
      ),
    );
  }
}
