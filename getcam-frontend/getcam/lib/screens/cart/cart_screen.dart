import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/cart_service.dart';
import '../../services/product_service.dart';
import '../payment/payment_screen.dart';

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

  bool _isChecking = false;
  bool _isSubmitting = false;

  int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  String _formatRupiah(double value) {
    final digits = value.round().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);

      final remaining = digits.length - i;
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }

    return 'Rp $buffer';
  }

  int get _totalDays {
    if (_tanggalMulai == null || _tanggalSelesai == null) {
      return 0;
    }

    return _tanggalSelesai!.difference(_tanggalMulai!).inDays + 1;
  }

  double get _grandTotal => _cart.items.fold(
    0,
    (total, item) =>
        total + item.product.pricePerDay * item.quantity * _totalDays,
  );

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();

    final initial = isStart
        ? (_tanggalMulai ?? now)
        : (_tanggalSelesai ?? _tanggalMulai ?? now);

    final selected = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );

    if (selected == null || !mounted) return;

    setState(() {
      if (isStart) {
        _tanggalMulai = selected;

        if (_tanggalSelesai != null && _tanggalSelesai!.isBefore(selected)) {
          _tanggalSelesai = null;
        }
      } else {
        if (_tanggalMulai == null || selected.isBefore(_tanggalMulai!)) {
          return;
        }

        _tanggalSelesai = selected;
      }
    });
  }

  Future<void> _checkout() async {
    if (_cart.isEmpty) return;

    if (_tanggalMulai == null || _tanggalSelesai == null) {
      _showMessage('Pilih tanggal mulai dan selesai terlebih dahulu.');
      return;
    }

    if (_tanggalSelesai!.isBefore(_tanggalMulai!)) {
      _showMessage('Tanggal selesai tidak boleh sebelum tanggal mulai.');
      return;
    }

    if (_isChecking || _isSubmitting) return;

    setState(() {
      _isChecking = true;
    });

    try {
      for (final item in _cart.items) {
        final availability = await _productService.checkProductAvailability(
          productId: item.product.id,
          branchId: widget.branchId,
          tanggalMulai: _formatDate(_tanggalMulai!),
          tanggalSelesai: _formatDate(_tanggalSelesai!),
        );

        // Mendukung response yang dibungkus product maupun tidak.
        final productData = availability?['product'];

        final stockData = productData is Map
            ? productData['stok_tersedia']
            : availability?['stok_tersedia'];

        final availableStock = _toInt(stockData);

        if (availableStock < item.quantity) {
          throw Exception(
            'Stok ${item.product.name} tidak mencukupi. '
            'Tersedia: $availableStock',
          );
        }
      }

      if (!mounted) return;

      setState(() {
        _isChecking = false;
        _isSubmitting = true;
      });

      final response = await _productService.createRental(
        branchId: widget.branchId,
        tanggalMulai: _formatDate(_tanggalMulai!),
        tanggalSelesai: _formatDate(_tanggalSelesai!),
        products: _cart.items
            .map(
              (item) => {
                'product_id': item.product.id,
                'jumlah': item.quantity,
              },
            )
            .toList(),
      );

      if (!mounted) return;

      final rental = response?['rental'];

      if (rental is! Map) {
        throw Exception('Data penyewaan dari server tidak valid');
      }

      final rentalId = _toInt(rental['id_rental']);
      final totalHarga = _toDouble(rental['total_harga']);

      if (rentalId <= 0) {
        throw Exception('ID penyewaan tidak ditemukan');
      }

      setState(() {
        _isSubmitting = false;
      });

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            rentalId: rentalId,
            totalHarga: totalHarga > 0 ? totalHarga : _grandTotal,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isChecking = false;
        _isSubmitting = false;
      });

      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Keranjang',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
      body: AnimatedBuilder(
        animation: _cart,
        builder: (context, _) {
          if (_cart.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shopping_cart_outlined, size: 64),
                  const SizedBox(height: 12),
                  Text(
                    'Keranjang masih kosong',
                    style: GoogleFonts.poppins(fontSize: 16),
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ..._cart.items.map(_buildCartItem),

              const SizedBox(height: 20),

              Text(
                'Tanggal Penyewaan',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 10),

              _buildDateTile(
                title: 'Tanggal Mulai',
                value: _tanggalMulai == null
                    ? 'Pilih tanggal mulai'
                    : _formatDate(_tanggalMulai!),
                onTap: () => _pickDate(isStart: true),
              ),

              const SizedBox(height: 10),

              _buildDateTile(
                title: 'Tanggal Selesai',
                value: _tanggalSelesai == null
                    ? 'Pilih tanggal selesai'
                    : _formatDate(_tanggalSelesai!),
                onTap: () => _pickDate(isStart: false),
              ),

              const SizedBox(height: 20),

              _buildSummary(),

              const SizedBox(height: 20),

              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isChecking || _isSubmitting ? null : _checkout,
                  child: _isChecking || _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          'Lanjutkan Penyewaan',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCartItem(CartItem item) {
    final product = item.product;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                  ? Image.network(
                      product.imageUrl!,
                      width: 76,
                      height: 76,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(
                        width: 76,
                        height: 76,
                        child: Icon(Icons.image_not_supported),
                      ),
                    )
                  : const SizedBox(
                      width: 76,
                      height: 76,
                      child: Icon(Icons.camera_alt_outlined),
                    ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),

                  Text(
                    '${product.formattedPrice} / hari',
                    style: GoogleFonts.poppins(fontSize: 12),
                  ),

                  const SizedBox(height: 8),

                  Row(
                    children: [
                      IconButton(
                        onPressed: () => _cart.decrease(product.id),
                        icon: const Icon(Icons.remove_circle_outline),
                        visualDensity: VisualDensity.compact,
                      ),

                      Text('${item.quantity}'),

                      IconButton(
                        onPressed: () => _cart.increase(product.id),
                        icon: const Icon(Icons.add_circle_outline),
                        visualDensity: VisualDensity.compact,
                      ),

                      const Spacer(),

                      IconButton(
                        onPressed: () => _cart.remove(product.id),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateTile({
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return ListTile(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      title: Text(title),
      subtitle: Text(value),
      trailing: const Icon(Icons.calendar_month_outlined),
      onTap: onTap,
    );
  }

  Widget _buildSummary() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ringkasan',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),

            const SizedBox(height: 10),

            _summaryRow('Jumlah produk', '${_cart.totalItems} item'),

            _summaryRow('Durasi sewa', '$_totalDays hari'),

            const Divider(),

            _summaryRow('Total biaya', _formatRupiah(_grandTotal), bold: true),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String title, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
