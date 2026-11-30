import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/cart_service.dart';
import '../../services/product_service.dart';

class PaymentScreen extends StatefulWidget {
  final int rentalId;
  final double totalHarga;
  final bool clearCartOnSuccess;

  const PaymentScreen({
    super.key,
    required this.rentalId,
    required this.totalHarga,
    this.clearCartOnSuccess = true,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final ProductService _productService = ProductService();

  String _selectedMethod = 'transfer';
  bool _isLoading = false;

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

  Future<void> _pay() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final response = await _productService.simulatePayment(
        rentalId: widget.rentalId,
        metodePembayaran: _selectedMethod,
      );

      if (!mounted) return;

      final payment = response?['payment'];
      final paymentStatus =
          payment is Map ? payment['status']?.toString() : null;

      setState(() => _isLoading = false);

      if (paymentStatus == 'success') {
        if (widget.clearCartOnSuccess) {
          CartService.instance.clear();
        }

        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 60,
            ),
            title: const Text('Pembayaran Berhasil'),
            content: Text(
              'Penyewaan #${widget.rentalId} berhasil dibayar.',
              textAlign: TextAlign.center,
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  Navigator.popUntil(
                    context,
                    (route) => route.isFirst,
                  );
                },
                child: const Text('Selesai'),
              ),
            ],
          ),
        );
      } else {
        _showMessage('Pembayaran belum berhasil.');
      }
    } catch (error) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
      );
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
      appBar: AppBar(
        title: Text(
          'Pembayaran',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(
                    Icons.receipt_long_outlined,
                    size: 42,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Total Pembayaran',
                    style: GoogleFonts.poppins(
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatRupiah(widget.totalHarga),
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'ID Penyewaan: #${widget.rentalId}',
                    style: GoogleFonts.poppins(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          Text(
            'Pilih Metode Pembayaran',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 12),

          _buildMethod(
            value: 'transfer',
            title: 'Transfer Bank',
            subtitle: 'Pembayaran melalui transfer',
            icon: Icons.account_balance_outlined,
          ),

          _buildMethod(
            value: 'e-wallet',
            title: 'E-Wallet',
            subtitle: 'Pembayaran dompet digital',
            icon: Icons.account_balance_wallet_outlined,
          ),

          _buildMethod(
            value: 'cash',
            title: 'Cash',
            subtitle: 'Pembayaran tunai',
            icon: Icons.money_outlined,
          ),

          const SizedBox(height: 24),

          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _pay,
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      'Bayar Sekarang',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),

          const SizedBox(height: 12),

          Text(
            'Pembayaran ini merupakan simulasi untuk keperluan aplikasi.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMethod({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final selected = _selectedMethod == value;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, size: 28),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: GoogleFonts.poppins(fontSize: 11),
        ),
        trailing: Icon(
          selected
              ? Icons.radio_button_checked
              : Icons.radio_button_unchecked,
          color: selected
              ? Theme.of(context).primaryColor
              : Colors.grey,
        ),
        selected: selected,
        onTap: _isLoading
            ? null
            : () => setState(() => _selectedMethod = value),
      ),
    );
  }
}