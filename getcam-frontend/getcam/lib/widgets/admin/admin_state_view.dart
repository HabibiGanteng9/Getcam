import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';

/// Menampilkan satu dari tiga kondisi standar: loading, error, atau kosong.
///
/// Dipakai di semua layar admin agar tampilan konsisten dan tidak ada
/// duplikasi blok loading/error di setiap halaman.
class AdminStateView extends StatelessWidget {
  final bool isLoading;
  final String? error;
  final bool isEmpty;
  final String emptyTitle;
  final String emptyMessage;
  final IconData emptyIcon;
  final VoidCallback? onRetry;
  final Widget? child;

  const AdminStateView({
    super.key,
    this.isLoading = false,
    this.error,
    this.isEmpty = false,
    this.emptyTitle = 'Belum ada data',
    this.emptyMessage = 'Data akan tampil di sini setelah tersedia.',
    this.emptyIcon = Icons.inbox_outlined,
    this.onRetry,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (error != null) {
      return _buildMessage(
        icon: Icons.cloud_off_outlined,
        color: AppTheme.errorRed,
        title: 'Gagal memuat data',
        message: error!,
        action: onRetry == null
            ? null
            : ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba Lagi'),
              ),
      );
    }

    if (isEmpty) {
      return _buildMessage(
        icon: emptyIcon,
        color: AppTheme.accentStrong,
        title: emptyTitle,
        message: emptyMessage,
      );
    }

    return child ?? const SizedBox.shrink();
  }

  Widget _buildMessage({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
    Widget? action,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 38, color: color),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12,
                height: 1.5,
                color: AppTheme.greyDark,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 18),
              action,
            ],
          ],
        ),
      ),
    );
  }
}
