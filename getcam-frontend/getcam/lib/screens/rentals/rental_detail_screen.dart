
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../services/rental_service.dart';

class RentalDetailScreen extends StatefulWidget {
  final int rentalId;

  const RentalDetailScreen({
    super.key,
    required this.rentalId,
  });

  @override
  State<RentalDetailScreen> createState() => _RentalDetailScreenState();
}

class _RentalDetailScreenState extends State<RentalDetailScreen> {
  final RentalService _rentalService = RentalService();

  Map<String, dynamic>? _rental;
  List<dynamic> _products = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _rentalService.getRentalById(
        widget.rentalId,
      );

      if (!mounted) return;

      setState(() {
        _rental = response['rental'] as Map<String, dynamic>?;
        _products = response['products'] as List<dynamic>? ?? [];
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

 int _toInt(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.round();

  final text = value.toString().trim();

  final decimalValue = double.tryParse(text);
  if (decimalValue != null) return decimalValue.round();

  final cleaned = text.replaceAll(RegExp(r'[^0-9-]'), '');
  return int.tryParse(cleaned) ?? 0;
}

String _formatPrice(dynamic value) {
  final price = _toInt(value);
  final digits = price.toString();
  final buffer = StringBuffer();

  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }

  return 'Rp $buffer';
}

  String _formatDate(dynamic value) {
    if (value == null) return '-';

    try {
      final date = DateTime.parse(value.toString());
      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return value.toString();
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return const Color(0xFF2563EB);
      case 'pending':
        return const Color(0xFFF59E0B);
      case 'completed':
        return const Color(0xFF16A34A);
      case 'active':
        return const Color(0xFF0891B2);
      default:
        return AppTheme.greyDark;
    }
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return 'Dibayar';
      case 'pending':
        return 'Menunggu Pembayaran';
      case 'completed':
        return 'Selesai';
      case 'active':
        return 'Sedang Disewa';
      default:
        return status;
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppTheme.greyDark,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> product) {
    final imageUrl = product['foto_product']?.toString();
    final quantity = _toInt(product['jumlah']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 68,
              height: 68,
              color: const Color(0xFFEFF6FF),
              child: imageUrl != null && imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.camera_alt_outlined,
                        color: AppTheme.accent,
                        size: 30,
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt_outlined,
                      color: AppTheme.accent,
                      size: 30,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product['nama_product']?.toString() ?? 'Produk',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$quantity barang',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppTheme.greyDark,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _formatPrice(product['subtotal']),
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final rental = _rental!;
    final status = rental['status']?.toString() ?? '-';

    return RefreshIndicator(
      onRefresh: _loadDetail,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rental #${rental['id_rental']}',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _statusColor(status),
                    ),
                  ),
                ),
                const Divider(height: 28),
                _buildInfoRow(
                  'Cabang',
                  rental['nama_cabang']?.toString() ?? '-',
                ),
                _buildInfoRow(
                  'Alamat',
                  rental['alamat_cabang']?.toString() ?? '-',
                ),
                _buildInfoRow(
                  'Tanggal Mulai',
                  _formatDate(rental['tanggal_mulai']),
                ),
                _buildInfoRow(
                  'Tanggal Selesai',
                  _formatDate(rental['tanggal_selesai']),
                ),
                _buildInfoRow(
                  'Tanggal Pengembalian',
                  _formatDate(rental['tanggal_pengembalian']),
                ),
                _buildInfoRow(
                  'Tanggal Transaksi',
                  _formatDate(rental['created_at']),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Barang yang Disewa',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          if (_products.isEmpty)
            Text(
              'Tidak ada detail barang.',
              style: GoogleFonts.poppins(fontSize: 12),
            )
          else
            ..._products.map(
              (item) => _buildProductCard(
                Map<String, dynamic>.from(item as Map),
              ),
            ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _buildInfoRow(
                  'Total Penyewaan',
                  _formatPrice(rental['total_harga']),
                ),
                _buildInfoRow(
                  'Denda',
                  _formatPrice(rental['denda']),
                ),
                const Divider(height: 24),
                _buildInfoRow(
                  'Total Denda',
                  _formatPrice(rental['denda']),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(
          'Detail Penyewaan',
          style: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: AppTheme.primary,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.primary,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Gagal memuat detail penyewaan',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _loadDetail,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                )
              : _rental == null
                  ? const Center(child: Text('Data penyewaan tidak ditemukan'))
                  : _buildContent(),
    );
  }
}
