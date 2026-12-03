import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/admin_rental_model.dart';
import '../../../services/admin_service.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/admin/admin_page_header.dart';
import '../../../widgets/admin/admin_search_field.dart';
import '../../../widgets/admin/admin_state_view.dart';
import '../../../widgets/admin/status_badge.dart';
import 'admin_rental_detail_screen.dart';

/// Daftar seluruh transaksi penyewaan dari `GET /api/rentals/admin/all`.
class AdminRentalListScreen extends StatefulWidget {
  const AdminRentalListScreen({super.key});

  @override
  State<AdminRentalListScreen> createState() => _AdminRentalListScreenState();
}

class _AdminRentalListScreenState extends State<AdminRentalListScreen> {
  final AdminService _service = AdminService();

  List<AdminRental> _rentals = [];
  bool _isLoading = true;
  String? _error;

  String _search = '';
  String _statusFilter = 'semua';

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
        _rentals = rentals;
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

  List<AdminRental> get _filtered {
    final keyword = _search.trim().toLowerCase();

    return _rentals.where((rental) {
      if (_statusFilter != 'semua' &&
          rental.status.toLowerCase() != _statusFilter) {
        return false;
      }
      if (keyword.isEmpty) return true;

      return rental.id.toString().contains(keyword) ||
          rental.username.toLowerCase().contains(keyword) ||
          rental.email.toLowerCase().contains(keyword) ||
          rental.namaCabang.toLowerCase().contains(keyword);
    }).toList();
  }

  Future<void> _openDetail(AdminRental rental) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminRentalDetailScreen(rental: rental),
      ),
    );

    if (changed == true) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: AdminStateView(
        isLoading: _isLoading,
        error: _error,
        onRetry: _load,
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    final filtered = _filtered;

    return RefreshIndicator(
      color: AppTheme.accentStrong,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          AdminPageHeader(
            title: 'Manajemen Penyewaan',
            subtitle: '${_rentals.length} transaksi tercatat',
          ),
          const SizedBox(height: 16),
          AdminSearchField(
            hint: 'Cari nomor, nama, email, atau cabang',
            value: _search,
            onChanged: (value) => setState(() => _search = value),
          ),
          const SizedBox(height: 10),
          AdminFilterChips(
            options: const ['semua', ...Formatters.statusRentalOptions],
            selected: _statusFilter,
            onSelected: (value) => setState(() => _statusFilter = value),
            labelBuilder: (value) => value == 'semua'
                ? 'Semua'
                : Formatters.statusRental(value),
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Text(
                _rentals.isEmpty
                    ? 'Belum ada transaksi penyewaan.'
                    : 'Tidak ada transaksi yang cocok dengan filter.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppTheme.greyDark,
                ),
              ),
            )
          else
            ...filtered.map(_buildRentalCard),
        ],
      ),
    );
  }

  Widget _buildRentalCard(AdminRental rental) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppTheme.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        onTap: () => _openDetail(rental),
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
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.end,
                    children: [
                      StatusBadge.rental(rental.status),
                      StatusBadge.pembayaran(rental.statusPembayaran),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildInfoLine(
                Icons.person_outline_rounded,
                '${rental.username} · ${rental.email}',
              ),
              const SizedBox(height: 5),
              _buildInfoLine(
                Icons.storefront_outlined,
                rental.namaCabang,
              ),
              const SizedBox(height: 5),
              _buildInfoLine(
                Icons.calendar_today_outlined,
                '${Formatters.tanggal(rental.tanggalMulai)} – '
                '${Formatters.tanggal(rental.tanggalSelesai)}',
              ),
              if (rental.terlambat) ...[
                const SizedBox(height: 5),
                _buildInfoLine(
                  Icons.warning_amber_rounded,
                  'Terlambat ${rental.hariTerlambat} hari',
                  color: AppTheme.errorRed,
                ),
              ],
              const Divider(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      Formatters.rupiah(rental.totalHarga),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.accentStrong,
                      ),
                    ),
                  ),
                  if (rental.denda > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.errorRed.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Denda ${Formatters.rupiah(rental.denda)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.errorRed,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Text(
                    'Detail',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.accentStrong,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: AppTheme.accentStrong,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoLine(IconData icon, String text, {Color? color}) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color ?? AppTheme.grey),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: color ?? AppTheme.greyDark,
            ),
          ),
        ),
      ],
    );
  }
}
