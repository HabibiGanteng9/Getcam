import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/admin_rental_model.dart';
import '../../../models/rental_detail_model.dart';
import '../../../services/admin_service.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/admin/admin_confirm_dialog.dart';
import '../../../widgets/admin/admin_page_header.dart';
import '../../../widgets/admin/status_badge.dart';

/// Detail satu penyewaan beserta aksi pengembalian.
///
/// Rincian barang dan pembayaran diambil dari `GET /api/rentals/admin/:id`
/// (khusus admin). Data ringkas dari daftar dipakai agar halaman langsung
/// terisi sebelum detail selesai dimuat.
class AdminRentalDetailScreen extends StatefulWidget {
  final AdminRental rental;

  const AdminRentalDetailScreen({super.key, required this.rental});

  @override
  State<AdminRentalDetailScreen> createState() =>
      _AdminRentalDetailScreenState();
}

class _AdminRentalDetailScreenState extends State<AdminRentalDetailScreen> {
  final AdminService _service = AdminService();

  bool _isProcessing = false;
  Map<String, dynamic>? _hasilPengembalian;

  AdminRentalDetail? _detail;
  bool _isLoadingDetail = true;
  String? _detailError;

  AdminRental get _rental => widget.rental;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    if (!mounted) return;

    setState(() {
      _isLoadingDetail = true;
      _detailError = null;
    });

    try {
      final detail = await _service.getRentalDetail(_rental.id);

      if (!mounted) return;

      setState(() {
        _detail = detail;
        _isLoadingDetail = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _detailError = e.toString().replaceFirst('Exception: ', '');
        _isLoadingDetail = false;
      });
    }
  }

  Future<void> _processReturn() async {
    if (_isProcessing) return;

    final confirmed = await AdminConfirmDialog.show(
      context,
      title: 'Proses Pengembalian?',
      message:
          'Barang untuk Rental #${_rental.id} akan ditandai sudah kembali '
          'hari ini. Tindakan ini tidak dapat dibatalkan.',
      confirmLabel: 'Proses',
      note: 'Denda keterlambatan dihitung otomatis oleh server.',
    );

    if (!confirmed || !mounted) return;

    setState(() => _isProcessing = true);

    try {
      final result = await _service.returnRental(_rental.id);

      if (!mounted) return;

      setState(() {
        _hasilPengembalian = result;
        _isProcessing = false;
      });

      await _showResultDialog(result);
      await _loadDetail();
    } catch (e) {
      if (!mounted) return;

      setState(() => _isProcessing = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: GoogleFonts.poppins(fontSize: 12),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showResultDialog(Map<String, dynamic> result) async {
    final totalDenda = Formatters.toDouble(result['total_denda']);
    final hariTerlambat = Formatters.toInt(result['hari_terlambat']);
    final totalBarang = Formatters.toInt(result['total_barang']);
    final dendaPerBarang = Formatters.toDouble(result['denda_per_barang']);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        ),
        icon: Icon(
          totalDenda > 0 ? Icons.warning_amber_rounded : Icons.check_circle,
          size: 52,
          color: totalDenda > 0
              ? AppTheme.warning
              : AppTheme.successGreen,
        ),
        title: Text(
          'Pengembalian Berhasil',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Rental #${_rental.id} telah ditandai selesai.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppTheme.greyDark,
              ),
            ),
            const SizedBox(height: 16),
            _buildResultRow('Jumlah barang', '$totalBarang unit'),
            _buildResultRow('Hari terlambat', '$hariTerlambat hari'),
            _buildResultRow(
              'Denda per barang',
              Formatters.rupiah(dendaPerBarang),
            ),
            const Divider(height: 22),
            _buildResultRow(
              'Total denda',
              Formatters.rupiah(totalDenda),
              bold: true,
              color: totalDenda > 0 ? AppTheme.errorRed : null,
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentStrong,
              foregroundColor: AppTheme.white,
            ),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
  }

  Widget _buildResultRow(
    String label,
    String value, {
    bool bold = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppTheme.greyDark,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: color ?? AppTheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sudahDiproses = _hasilPengembalian != null;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Detail Penyewaan',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.primary,
          ),
        ),
        actions: [
          if (sudahDiproses)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(
                    'Tutup',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildHeaderCard(),
          const SizedBox(height: 16),
          _buildInfoCard(),
          const SizedBox(height: 16),
          _buildItemsSection(),
          const SizedBox(height: 16),
          _buildPaymentSection(),
          const SizedBox(height: 16),
          if (_hasilPengembalian != null) ...[
            _buildReturnResultCard(),
            const SizedBox(height: 16),
          ],
          const SizedBox(height: 4),
          if (_rental.bisaDikembalikan && !sudahDiproses)
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isProcessing ? null : _processReturn,
                icon: _isProcessing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.white,
                        ),
                      )
                    : const Icon(Icons.assignment_turned_in_outlined, size: 20),
                label: Text(
                  _isProcessing
                      ? 'Memproses...'
                      : 'Proses Pengembalian',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          if (!_rental.bisaDikembalikan && !sudahDiproses)
            _buildReturnUnavailable(),
        ],
      ),
    );
  }

  Widget _buildHeaderCard() {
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
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rental #${_rental.id}',
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              StatusBadge.rental(_rental.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Dibuat ${Formatters.tanggalWaktu(_rental.createdAt)}',
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: AppTheme.greyDark,
            ),
          ),
          const Divider(height: 26),
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.accentStrong.withValues(alpha: 0.12),
                child: Text(
                  _rental.username.isNotEmpty
                      ? _rental.username[0].toUpperCase()
                      : '?',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.accentStrong,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _rental.username,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primary,
                      ),
                    ),
                    Text(
                      _rental.email,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: AppTheme.greyDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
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
          const AdminPageHeader(title: 'Rincian Transaksi'),
          const SizedBox(height: 12),
          _buildInfoRow('Cabang', _rental.namaCabang),
          _buildInfoRow(
            'Tanggal Mulai',
            Formatters.tanggal(_rental.tanggalMulai),
          ),
          _buildInfoRow(
            'Tanggal Selesai',
            Formatters.tanggal(_rental.tanggalSelesai),
          ),
          _buildInfoRow('Durasi', '${_rental.jumlahHari} hari'),
          _buildInfoRow(
            'Tanggal Pengembalian',
            _rental.tanggalPengembalian == null
                ? 'Belum dikembalikan'
                : Formatters.tanggal(_rental.tanggalPengembalian),
          ),
          if (_rental.terlambat)
            _buildInfoRow(
              'Keterlambatan',
              '${_rental.hariTerlambat} hari',
              color: AppTheme.errorRed,
            ),
          const Divider(height: 24),
          _buildInfoRow(
            'Total Penyewaan',
            Formatters.rupiah(_rental.totalHarga),
          ),
          _buildInfoRow(
            'Denda',
            Formatters.rupiah(_rental.denda),
            color: _rental.denda > 0 ? AppTheme.errorRed : null,
          ),
        ],
      ),
    );
  }

  Widget _buildReturnResultCard() {
    final result = _hasilPengembalian!;
    final totalDenda = Formatters.toDouble(result['total_denda']);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(
          color: totalDenda > 0
              ? AppTheme.warningLine
              : AppTheme.successLine,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                totalDenda > 0
                    ? Icons.warning_amber_rounded
                    : Icons.verified_outlined,
                size: 18,
                color: totalDenda > 0
                    ? AppTheme.warning
                    : AppTheme.successGreen,
              ),
              const SizedBox(width: 8),
              Text(
                'Hasil Pengembalian',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          _buildInfoRow(
            'Tanggal Pengembalian',
            Formatters.tanggal(result['tanggal_pengembalian']),
          ),
          _buildInfoRow(
            'Jumlah Barang',
            '${Formatters.toInt(result['total_barang'])} unit',
          ),
          _buildInfoRow(
            'Hari Terlambat',
            '${Formatters.toInt(result['hari_terlambat'])} hari',
          ),
          _buildInfoRow(
            'Denda per Barang',
            Formatters.rupiah(result['denda_per_barang']),
          ),
          _buildInfoRow(
            'Total Denda',
            Formatters.rupiah(totalDenda),
            color: totalDenda > 0 ? AppTheme.errorRed : null,
          ),
        ],
      ),
    );
  }

  Widget _buildReturnUnavailable() {
    final status = _rental.status.toLowerCase();
    final pesan = status == 'pending'
        ? 'Penyewaan belum dibayar, pengembalian belum dapat diproses.'
        : 'Penyewaan sudah selesai atau dibatalkan.';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.canvas,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppTheme.greyDark,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              pesan,
              style: GoogleFonts.poppins(
                fontSize: 10,
                height: 1.5,
                color: AppTheme.greyDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsSection() {
    return _buildSectionCard(
      title: 'Rincian Barang',
      trailing: _detail == null
          ? null
          : Text(
              '${_detail!.totalUnit} unit',
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppTheme.greyDark,
              ),
            ),
      child: _isLoadingDetail
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            )
          : _detailError != null
              ? _buildSectionError(_detailError!)
              : _detail == null || _detail!.items.isEmpty
                  ? Text(
                      'Tidak ada rincian barang yang tercatat.',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppTheme.greyDark,
                      ),
                    )
                  : Column(
                      children: [
                        ..._detail!.items.map(_buildItemRow),
                        const Divider(height: 22),
                        _buildInfoRow(
                          'Subtotal Barang',
                          Formatters.rupiah(
                            _detail!.items.fold<double>(
                              0,
                              (total, item) => total + item.subtotal,
                            ),
                          ),
                        ),
                      ],
                    ),
    );
  }

  Widget _buildItemRow(RentalDetailItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.canvas,
              borderRadius: BorderRadius.circular(9),
            ),
            clipBehavior: Clip.antiAlias,
            child: item.fotoProduct != null && item.fotoProduct!.isNotEmpty
                ? Image.network(
                    item.fotoProduct!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.image_not_supported_outlined,
                      size: 16,
                      color: AppTheme.grey,
                    ),
                  )
                : const Icon(
                    Icons.inventory_2_outlined,
                    size: 16,
                    color: AppTheme.grey,
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.namaProduct,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.jumlah} × ${Formatters.rupiah(item.hargaPerHari)} / hari',
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    color: AppTheme.greyDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            Formatters.rupiah(item.subtotal),
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSection() {
    final payment = _detail?.payment ?? _rental.pembayaran;

    return _buildSectionCard(
      title: 'Pembayaran',
      trailing: payment == null
          ? null
          : StatusBadge.pembayaran(payment.status),
      child: payment == null
          ? Text(
              'Belum ada pembayaran tercatat untuk penyewaan ini.',
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: AppTheme.greyDark,
              ),
            )
          : Column(
              children: [
                _buildInfoRow('Metode', payment.metode ?? '-'),
                _buildInfoRow(
                  'Jumlah Dibayar',
                  Formatters.rupiah(payment.jumlahBayar),
                ),
                _buildInfoRow(
                  'Tanggal Bayar',
                  Formatters.tanggalWaktu(payment.tanggalPembayaran),
                ),
              ],
            ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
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
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const Divider(height: 22),
          child,
        ],
      ),
    );
  }

  Widget _buildSectionError(String message) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: GoogleFonts.poppins(
            fontSize: 11,
            color: AppTheme.errorRed,
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _loadDetail,
          icon: const Icon(Icons.refresh_rounded, size: 16),
          label: Text(
            'Coba Lagi',
            style: GoogleFonts.poppins(fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: AppTheme.greyDark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color ?? AppTheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
