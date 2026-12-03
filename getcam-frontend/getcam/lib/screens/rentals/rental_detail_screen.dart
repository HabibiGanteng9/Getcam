import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../services/rental_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_state_views.dart';
import '../../widgets/customer/app_top_bar.dart';
import '../../widgets/customer/product_card.dart';
import '../../widgets/customer/status_badge.dart';

/// Detail satu penyewaan: status, jadwal, barang, dan rincian biaya.
class RentalDetailScreen extends StatefulWidget {
  final int rentalId;

  const RentalDetailScreen({super.key, required this.rentalId});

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
      final response = await _rentalService.getRentalById(widget.rentalId);

      if (!mounted) return;

      setState(() {
        _rental = response['rental'] as Map<String, dynamic>?;
        _products = response['products'] as List<dynamic>? ?? [];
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
      backgroundColor: AppTheme.canvas,
      appBar: const AppTopBar(title: 'Detail Penyewaan'),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          AppSkeleton(height: 150, radius: 16),
          SizedBox(height: 12),
          AppSkeleton(height: 84, radius: 16),
          SizedBox(height: 12),
          AppSkeleton(height: 84, radius: 16),
        ],
      );
    }

    if (_error != null) {
      return AppErrorState(message: _error!, onRetry: _loadDetail);
    }

    final rental = _rental;

    if (rental == null) {
      return const AppEmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'Data tidak ditemukan',
        message: 'Penyewaan ini tidak tersedia atau bukan milik akun Anda.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDetail,
      color: AppTheme.accentStrong,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          _buildHeaderCard(rental),
          const SizedBox(height: 16),
          Text('Barang yang Disewa', style: AppTheme.titleSection),
          const SizedBox(height: 10),
          if (_products.isEmpty)
            AppCard(
              child: Text(
                'Tidak ada rincian barang pada penyewaan ini.',
                style: AppTheme.body,
              ),
            )
          else
            for (final item in _products) ...[
              _RentalProductCard(
                product: Map<String, dynamic>.from(item as Map),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 8),
          _buildCostCard(rental),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(Map<String, dynamic> rental) {
    final status = rental['status']?.toString();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Sewa #${rental['id_rental'] ?? '-'}',
                  style: AppTheme.titleScreen,
                ),
              ),
              RentalStatusBadge(status: status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            Formatters.tanggalWaktu(rental['created_at']),
            style: AppTheme.caption,
          ),
          const Divider(height: 22, color: AppTheme.line),
          AppInfoRow(
            label: 'Cabang',
            value: rental['nama_cabang']?.toString() ?? '-',
          ),
          AppInfoRow(
            label: 'Alamat',
            value: rental['alamat_cabang']?.toString() ?? '-',
          ),
          AppInfoRow(
            label: 'Tanggal sewa',
            value: '${Formatters.tanggalSingkat(rental['tanggal_mulai'])}'
                ' – ${Formatters.tanggalSingkat(rental['tanggal_selesai'])}',
          ),
          if (rental['tanggal_pengembalian'] != null)
            AppInfoRow(
              label: 'Dikembalikan',
              value: Formatters.tanggalSingkat(
                rental['tanggal_pengembalian'],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCostCard(Map<String, dynamic> rental) {
    final totalSewa = Formatters.toInt(rental['total_harga']);
    final denda = Formatters.toInt(rental['denda']);
    final totalAkhir = totalSewa + denda;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Rincian Biaya', style: AppTheme.titleSection),
          const SizedBox(height: 6),
          AppInfoRow(
            label: 'Total penyewaan',
            value: Formatters.rupiah(totalSewa),
          ),
          // `rentals.denda` sudah merupakan total denda, jadi hanya
          // ditampilkan sekali — tidak diulang sebagai "Denda" dan
          // "Total Denda" seperti versi lama.
          if (denda > 0)
            AppInfoRow(
              label: 'Denda keterlambatan',
              value: Formatters.rupiah(denda),
              valueColor: AppTheme.errorRed,
            ),
          const Divider(height: 17, color: AppTheme.line),
          AppInfoRow(
            label: 'Total dibayar',
            value: Formatters.rupiah(totalAkhir),
            strong: true,
            valueColor: AppTheme.accentStrong,
          ),
          if (denda == 0) ...[
            const SizedBox(height: 6),
            Text('Tidak ada denda untuk penyewaan ini.', style: AppTheme.caption),
          ],
        ],
      ),
    );
  }
}

class _RentalProductCard extends StatelessWidget {
  final Map<String, dynamic> product;

  const _RentalProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final name = product['nama_product']?.toString() ?? 'Produk';
    final category = product['nama_category']?.toString() ?? '';
    final tint = CategoryVisual.color(category);
    final imageUrl = product['foto_product']?.toString();
    final quantity = Formatters.toInt(product['jumlah']);

    final fallback = Center(
      child: Icon(
        CategoryVisual.icon(category),
        size: 26,
        color: tint,
      ),
    );

    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: ColoredBox(
                color: tint.withValues(alpha: 0.08),
                child: imageUrl == null || imageUrl.isEmpty
                    ? fallback
                    : Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => fallback,
                      ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.titleCard,
                ),
                const SizedBox(height: 3),
                Text(
                  '$quantity unit · '
                  '${Formatters.rupiah(product['harga_per_hari'])}/hari',
                  style: AppTheme.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            Formatters.rupiah(product['subtotal']),
            style: AppTheme.tabular(
              fontSize: 12.5,
              weight: FontWeight.w600,
              color: AppTheme.accentStrong,
            ),
          ),
        ],
      ),
    );
  }
}
