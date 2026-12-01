import 'package:flutter/material.dart';

import '../../../config/theme.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/common/app_card.dart';
import '../../../widgets/common/app_state_views.dart';
import '../../../widgets/customer/app_top_bar.dart';
import '../../../widgets/customer/status_badge.dart';
import '../../../services/rental_service.dart';
import '../../rentals/rental_detail_screen.dart';

/// Tab riwayat: daftar penyewaan milik pengguna yang sedang masuk.
class RentalsTab extends StatefulWidget {
  final int refreshTrigger;

  const RentalsTab({super.key, this.refreshTrigger = 0});

  @override
  State<RentalsTab> createState() => _RentalsTabState();
}

class _RentalsTabState extends State<RentalsTab> {
  final _rentalService = RentalService();

  List<Map<String, dynamic>> _rentals = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant RentalsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final rentals = await _rentalService.getMyRentals();
      if (!mounted) return;
      setState(() {
        _rentals = rentals
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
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

  Future<void> _openDetail(int rentalId) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RentalDetailScreen(rentalId: rentalId),
      ),
    );

    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CustomerPageHeader(
            title: 'Riwayat Sewa',
            subtitle: 'Semua transaksi penyewaan Anda.',
          ),
          const SizedBox(height: 16),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return ListView.separated(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const AppSkeleton(height: 132, radius: 16),
      );
    }

    if (_error != null) {
      return AppErrorState(message: _error!, onRetry: _load);
    }

    if (_rentals.isEmpty) {
      return const AppEmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'Belum ada penyewaan',
        message: 'Sewa kamera pertama Anda dari tab Katalog, lalu riwayatnya '
            'akan muncul di sini.',
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.accentStrong,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: _rentals.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          return _RentalCard(
            rental: _rentals[index],
            onTap: () {
              final id = Formatters.toInt(_rentals[index]['id_rental']);
              if (id > 0) _openDetail(id);
            },
          );
        },
      ),
    );
  }
}

class _RentalCard extends StatelessWidget {
  final Map<String, dynamic> rental;
  final VoidCallback onTap;

  const _RentalCard({required this.rental, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final status = rental['status']?.toString();
    final id = rental['id_rental']?.toString() ?? '-';

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Sewa #$id', style: AppTheme.titleCard),
              ),
              RentalStatusBadge(status: status),
            ],
          ),
          const SizedBox(height: 10),
          AppInfoRow(
            label: 'Cabang',
            value: rental['nama_cabang']?.toString() ?? '-',
          ),
          AppInfoRow(
            label: 'Tanggal',
            value: '${Formatters.tanggalSingkat(rental['tanggal_mulai'])}'
                ' – ${Formatters.tanggalSingkat(rental['tanggal_selesai'])}',
          ),
          const Divider(height: 17, color: AppTheme.line),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text('Total', style: AppTheme.labelSmall),
              ),
              Text(
                Formatters.rupiah(rental['total_harga']),
                style: AppTheme.tabular(
                  fontSize: 14,
                  weight: FontWeight.w700,
                  color: AppTheme.accentStrong,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
