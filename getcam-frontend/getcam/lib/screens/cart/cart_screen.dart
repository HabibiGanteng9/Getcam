import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../services/cart_service.dart';
import '../../services/product_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_state_views.dart';
import '../../widgets/customer/app_top_bar.dart';
import '../../widgets/customer/product_card.dart';
import '../../widgets/customer/quantity_stepper.dart';
import '../payment/payment_screen.dart';

/// Keranjang penyewaan: daftar barang, tanggal sewa, dan ringkasan biaya.
///
/// Sebelum membuat penyewaan, stok tiap barang dicek ulang lewat
/// `/products/:id/availability` untuk tanggal yang dipilih.
class CartScreen extends StatefulWidget {
  final String branchId;

  const CartScreen({super.key, required this.branchId});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final CartService _cart = CartService.instance;
  final ProductService _productService = ProductService();

  DateTime? _tanggalMulai;
  DateTime? _tanggalSelesai;

  bool _isSubmitting = false;

  int get _totalDays {
    final mulai = _tanggalMulai;
    final selesai = _tanggalSelesai;

    if (mulai == null || selesai == null) return 0;

    return Formatters.durasiHari(mulai, selesai);
  }

  double get _grandTotal => _cart.items.fold(
        0,
        (total, item) =>
            total + item.product.pricePerDay * item.quantity * _totalDays,
      );

  Future<void> _pickDate({required bool isStart}) async {
    final today = DateTime.now();
    final firstDate = isStart ? today : (_tanggalMulai ?? today);
    final initial = isStart
        ? (_tanggalMulai ?? today)
        : (_tanggalSelesai ?? (_tanggalMulai ?? today));

    final selected = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(firstDate) ? firstDate : initial,
      firstDate: firstDate,
      lastDate: DateTime(today.year + 2),
      helpText: isStart ? 'Tanggal mulai sewa' : 'Tanggal selesai sewa',
    );

    if (selected == null || !mounted) return;

    setState(() {
      if (isStart) {
        _tanggalMulai = selected;

        if (_tanggalSelesai != null && _tanggalSelesai!.isBefore(selected)) {
          _tanggalSelesai = null;
        }
      } else {
        _tanggalSelesai = selected;
      }
    });
  }

  Future<void> _checkout() async {
    if (_cart.isEmpty || _isSubmitting) return;

    final mulai = _tanggalMulai;
    final selesai = _tanggalSelesai;

    if (mulai == null || selesai == null) {
      _showMessage('Pilih tanggal mulai dan selesai terlebih dahulu.');
      return;
    }

    if (selesai.isBefore(mulai)) {
      _showMessage('Tanggal selesai tidak boleh sebelum tanggal mulai.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      for (final item in _cart.items) {
        final availability = await _productService.checkProductAvailability(
          productId: item.product.id,
          branchId: widget.branchId,
          tanggalMulai: Formatters.tanggalApi(mulai),
          tanggalSelesai: Formatters.tanggalApi(selesai),
        );

        final productData = availability?['product'];
        final stockData = productData is Map
            ? productData['stok_tersedia']
            : availability?['stok_tersedia'];

        final availableStock = Formatters.toInt(stockData);

        if (availableStock < item.quantity) {
          throw Exception(
            'Stok ${item.product.name} tidak mencukupi. '
            'Tersedia: $availableStock',
          );
        }
      }

      final response = await _productService.createRental(
        branchId: widget.branchId,
        tanggalMulai: Formatters.tanggalApi(mulai),
        tanggalSelesai: Formatters.tanggalApi(selesai),
        products: _cart.items
            .map(
              (item) => {
                'product_id': item.product.id,
                'jumlah': item.quantity,
              },
            )
            .toList(),
      );

      final rental = response?['rental'];

      if (rental is! Map) {
        throw Exception('Data penyewaan dari server tidak valid');
      }

      final rentalId = Formatters.toInt(rental['id_rental']);
      final totalHarga = Formatters.toDouble(rental['total_harga']);

      if (rentalId <= 0) {
        throw Exception('ID penyewaan tidak ditemukan');
      }

      if (!mounted) return;

      setState(() => _isSubmitting = false);

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            rentalId: rentalId,
            totalHarga: totalHarga > 0 ? totalHarga : _grandTotal,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() => _isSubmitting = false);
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: const AppTopBar(title: 'Keranjang'),
      body: AnimatedBuilder(
        animation: _cart,
        builder: (context, _) {
          if (_cart.isEmpty) {
            return AppEmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'Keranjang masih kosong',
              message: 'Tambahkan barang dari katalog untuk mulai menyewa.',
              actionLabel: 'Kembali',
              onAction: () => Navigator.of(context).maybePop(),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              for (final item in _cart.items) ...[
                _CartItemCard(item: item, cart: _cart),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 10),
              Text('Tanggal Sewa', style: AppTheme.titleSection),
              const SizedBox(height: 10),
              AppCard(
                child: Column(
                  children: [
                    DateFieldTile(
                      label: 'Mulai',
                      value: _tanggalMulai == null
                          ? null
                          : Formatters.tanggalSingkat(_tanggalMulai),
                      onTap: () => _pickDate(isStart: true),
                    ),
                    const SizedBox(height: 12),
                    DateFieldTile(
                      label: 'Selesai',
                      value: _tanggalSelesai == null
                          ? null
                          : Formatters.tanggalSingkat(_tanggalSelesai),
                      onTap: () => _pickDate(isStart: false),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _buildSummary(),
              const SizedBox(height: 20),
              AppButton(
                label: 'Lanjutkan Penyewaan',
                onPressed: _checkout,
                isLoading: _isSubmitting,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummary() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ringkasan', style: AppTheme.titleSection),
          const SizedBox(height: 6),
          AppInfoRow(
            label: 'Jumlah produk',
            value: '${_cart.totalItems} item',
          ),
          AppInfoRow(
            label: 'Durasi sewa',
            value: _totalDays > 0 ? '$_totalDays hari' : 'Belum dipilih',
          ),
          const Divider(height: 17, color: AppTheme.line),
          AppInfoRow(
            label: 'Total biaya',
            value: Formatters.rupiah(_grandTotal),
            strong: true,
            valueColor: AppTheme.accentStrong,
          ),
        ],
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  final CartItem item;
  final CartService cart;

  const _CartItemCard({required this.item, required this.cart});

  @override
  Widget build(BuildContext context) {
    final product = item.product;
    final tint = CategoryVisual.color(product.categoryName);
    final imageUrl = product.imageUrl;

    final fallback = Center(
      child: Icon(
        CategoryVisual.icon(product.categoryName),
        size: 26,
        color: tint,
      ),
    );

    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            height: 64,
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.titleCard,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus dari keranjang',
                      onPressed: () => cart.remove(product.id),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${Formatters.rupiah(product.pricePerDay)}/hari',
                  style: AppTheme.price.copyWith(
                    color: AppTheme.accentStrong,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    QuantityStepper(
                      value: item.quantity,
                      max: product.stock < 1 ? 1 : product.stock,
                      compact: true,
                      onChanged: (value) {
                        if (value > item.quantity) {
                          cart.increase(product.id);
                        } else {
                          cart.decrease(product.id);
                        }
                      },
                    ),
                    const Spacer(),
                    Text(
                      Formatters.rupiah(
                        product.pricePerDay * item.quantity,
                      ),
                      style: AppTheme.tabular(
                        fontSize: 12.5,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
