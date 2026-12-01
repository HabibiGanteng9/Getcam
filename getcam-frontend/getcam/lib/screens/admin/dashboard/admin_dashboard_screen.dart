import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/admin_product_model.dart';
import '../../../models/admin_rental_model.dart';
import '../../../models/admin_stats_model.dart';
import '../../../models/admin_user_model.dart';
import '../../../models/user_model.dart';
import '../../../services/admin_service.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/admin/admin_page_header.dart';
import '../../../widgets/admin/admin_stat_card.dart';
import '../../../widgets/admin/admin_state_view.dart';
import '../../../widgets/admin/status_badge.dart';
import '../rentals/admin_rental_detail_screen.dart';

/// Ringkasan bisnis untuk admin.
///
/// Seluruh angka dihitung dari data nyata: seluruh produk
/// (`GET /products/admin/all`), seluruh penyewaan
/// (`GET /rentals/admin/all`), dan daftar pengguna (`GET /users`).
class AdminDashboardScreen extends StatefulWidget {
  final User user;

  const AdminDashboardScreen({super.key, required this.user});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final AdminService _service = AdminService();

  AdminStats? _stats;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _service.getAllProducts(),
        _service.getAllRentals(),
        _service.getUsers(),
      ]);

      final products = results[0] as List<AdminProduct>;
      final rentals = results[1] as List<AdminRental>;
      final users = results[2] as List<AdminUser>;

      if (!mounted) return;

      setState(() {
        _stats = AdminStats.from(
          products: products,
          rentals: rentals,
          users: users,
        );
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: RefreshIndicator(
        color: AppTheme.accentStrong,
        onRefresh: _load,
        child: AdminStateView(
          isLoading: _isLoading,
          error: _error,
          onRetry: _load,
          child: _buildContent(),
        ),
      ),
    );
  }

  Widget _buildContent() {
    final stats = _stats;

    if (stats == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: const [SizedBox(height: 200)],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        AdminPageHeader(
          title: 'Halo, ${widget.user.username}',
          subtitle: 'Ringkasan operasional GetCam hari ini.',
        ),
        const SizedBox(height: 20),
        _buildStatGrid(stats),
        const SizedBox(height: 24),
        _buildStatusSection(stats),
        const SizedBox(height: 24),
        _buildRecentSection(stats),
        const SizedBox(height: 24),
        _buildNote(),
      ],
    );
  }

  Widget _buildStatGrid(AdminStats stats) {
    final cards = [
      AdminStatCard(
        label: 'Total Produk',
        value: '${stats.totalProduk}',
        icon: Icons.inventory_2_outlined,
        color: AppTheme.accentStrong,
        hint: '${stats.totalProdukAktif} aktif',
      ),
      AdminStatCard(
        label: 'Total Transaksi',
        value: '${stats.totalTransaksi}',
        icon: Icons.receipt_long_outlined,
        color: AppTheme.accent,
        hint: '${stats.rentalAktif} berjalan',
      ),
      AdminStatCard(
        label: 'Total Pendapatan',
        value: Formatters.rupiah(stats.totalPendapatan),
        icon: Icons.payments_outlined,
        color: AppTheme.successGreen,
        hint: 'tanpa pending & batal',
      ),
      AdminStatCard(
        label: 'Total Denda',
        value: Formatters.rupiah(stats.totalDenda),
        icon: Icons.gavel_rounded,
        color: AppTheme.errorRed,
        hint: 'tercatat backend',
      ),
      AdminStatCard(
        label: 'Total Pengguna',
        value: '${stats.totalPengguna}',
        icon: Icons.people_outline_rounded,
        color: AppTheme.secondary,
        hint: '${stats.totalAdmin} administrator',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // Lima kartu: 5 kolom di layar lebar, 3 di tablet agar tidak ada
        // baris yang hanya berisi satu kartu.
        final columns = constraints.maxWidth >= 1100
            ? 5
            : constraints.maxWidth >= 760
                ? 3
                : constraints.maxWidth >= 520
                    ? 2
                    : 1;

        // `Wrap` dipakai agar tinggi kartu mengikuti isinya. `GridView`
        // memaksa tinggi tetap sehingga isi terpotong di layar sempit.
        final cardWidth =
            (constraints.maxWidth - (columns - 1) * 12) / columns;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: cards
              .map((card) => SizedBox(width: cardWidth, child: card))
              .toList(),
        );
      },
    );
  }

  Widget _buildStatusSection(AdminStats stats) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status Penyewaan',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: Formatters.statusRentalOptions.map((status) {
              final count = stats.statusCount(status);

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Formatters.statusRentalColor(status)
                      .withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$count',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Formatters.statusRentalColor(status),
                      ),
                    ),
                    Text(
                      Formatters.statusRental(status),
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: AppTheme.greyDark,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const Divider(height: 28),
          Row(
            children: [
              _buildMiniSummary(
                'Menunggu',
                '${stats.rentalMenunggu}',
                AppTheme.warning,
              ),
              const SizedBox(width: 10),
              _buildMiniSummary(
                'Berjalan',
                '${stats.rentalAktif}',
                AppTheme.secondary,
              ),
              const SizedBox(width: 10),
              _buildMiniSummary(
                'Selesai',
                '${stats.rentalSelesai}',
                AppTheme.successGreen,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniSummary(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.circle, size: 7, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppTheme.greyDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentSection(AdminStats stats) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Transaksi Terbaru',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          if (stats.rentalTerbaru.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Belum ada transaksi.',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppTheme.greyDark,
                ),
              ),
            )
          else
            ...stats.rentalTerbaru.map(_buildRecentTile),
        ],
      ),
    );
  }

  Widget _buildRecentTile(AdminRental rental) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.radiusControl),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AdminRentalDetailScreen(rental: rental),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rental #${rental.id} · ${rental.username}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${rental.namaCabang} · '
                    '${Formatters.tanggal(rental.createdAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppTheme.greyDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.rupiah(rental.totalHarga),
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.accentStrong,
                  ),
                ),
                const SizedBox(height: 4),
                StatusBadge.rental(rental.status),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Catatan asal angka statistik agar admin tahu dasar perhitungannya.
  Widget _buildNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.accentSoft,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: AppTheme.accentLine),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppTheme.accentStrong,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Pendapatan dihitung dari seluruh penyewaan berstatus dibayar, '
              'sedang disewa, dan selesai. Penyewaan yang masih menunggu '
              'pembayaran atau dibatalkan tidak dihitung.',
              style: GoogleFonts.poppins(
                fontSize: 10,
                height: 1.5,
                color: AppTheme.accentStrong,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
