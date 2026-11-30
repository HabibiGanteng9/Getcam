import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/admin_rental_model.dart';
import '../../../services/admin_service.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/admin/admin_page_header.dart';
import '../../../widgets/admin/admin_state_view.dart';
import '../../../widgets/admin/status_badge.dart';
import '../rentals/admin_rental_detail_screen.dart';

/// Daftar penyewaan yang memiliki denda.
///
/// Nominal denda berasal dari kolom `denda` yang dihitung backend saat
/// pengembalian diproses. Status pembayaran denda belum tersedia karena
/// tabel `payments` tidak diekspos oleh endpoint mana pun.
class AdminFineScreen extends StatefulWidget {
  const AdminFineScreen({super.key});

  @override
  State<AdminFineScreen> createState() => _AdminFineScreenState();
}

class _AdminFineScreenState extends State<AdminFineScreen> {
  final AdminService _service = AdminService();

  List<AdminRental> _rentals = [];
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
      final rentals = await _service.getAllRentals();

      if (!mounted) return;

      setState(() {
        _rentals = rentals.where((r) => r.denda > 0).toList();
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

  double get _totalDenda =>
      _rentals.fold(0, (total, rental) => total + rental.denda);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: RefreshIndicator(
        color: AppTheme.accent,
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
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        AdminPageHeader(
          title: 'Manajemen Denda',
          subtitle: '${_rentals.length} penyewaan dengan denda',
        ),
        const SizedBox(height: 16),
        _buildTotalCard(),
        const SizedBox(height: 16),
        if (_rentals.isEmpty)
          _buildEmptyState()
        else ...[
          ..._rentals.map(_buildFineCard),
          const SizedBox(height: 12),
          _buildRuleNote(),
        ],
      ],
    );
  }

  Widget _buildTotalCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1C2D45), Color(0xFF101B2D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.gavel_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Total Denda Tercatat',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            Formatters.rupiah(_totalDenda),
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Dihitung otomatis oleh server saat pengembalian diproses',
            style: GoogleFonts.poppins(
              fontSize: 9,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppTheme.successGreen.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_outlined,
              size: 34,
              color: AppTheme.successGreen,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Tidak Ada Denda',
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Semua penyewaan dikembalikan tepat waktu.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppTheme.greyDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFineCard(AdminRental rental) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdminRentalDetailScreen(rental: rental),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Rental #${rental.id}',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                  Text(
                    Formatters.rupiah(rental.denda),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.errorRed,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${rental.username} · ${rental.namaCabang}',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: AppTheme.greyDark,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Jatuh tempo ${Formatters.tanggal(rental.tanggalSelesai)} · '
                'dikembalikan ${Formatters.tanggal(rental.tanggalPengembalian)}',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: AppTheme.greyDark,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge.rental(rental.status),
                  _buildPaymentStatusUnavailable(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentStatusUnavailable() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            size: 11,
            color: AppTheme.greyDark,
          ),
          const SizedBox(width: 4),
          Text(
            'Status bayar belum tersedia',
            style: GoogleFonts.poppins(
              fontSize: 9,
              color: AppTheme.greyDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRuleNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.calculate_outlined,
            size: 18,
            color: AppTheme.accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aturan perhitungan backend',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E40AF),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'hari terlambat × jumlah barang × Rp 50.000',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: const Color(0xFF1E40AF),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
