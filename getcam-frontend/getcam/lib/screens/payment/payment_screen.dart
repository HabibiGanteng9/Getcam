import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../services/cart_service.dart';
import '../../services/product_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/customer/app_top_bar.dart';
import 'rental_success_screen.dart';

/// Satu metode pembayaran yang bisa dipilih.
class PaymentMethod {
  final String value;
  final String title;
  final String subtitle;
  final IconData icon;

  const PaymentMethod({
    required this.value,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

const List<PaymentMethod> paymentMethods = [
  PaymentMethod(
    value: 'transfer',
    title: 'Transfer Bank',
    subtitle: 'Bayar lewat mobile banking atau ATM',
    icon: Icons.account_balance_outlined,
  ),
  PaymentMethod(
    value: 'e-wallet',
    title: 'E-Wallet',
    subtitle: 'GoPay, OVO, DANA, dan sejenisnya',
    icon: Icons.account_balance_wallet_outlined,
  ),
  PaymentMethod(
    value: 'cash',
    title: 'Tunai',
    subtitle: 'Bayar langsung di cabang saat mengambil',
    icon: Icons.payments_outlined,
  ),
];

/// Layar pembayaran penyewaan.
///
/// Pembayaran masih disimulasikan backend (`POST /rentals/:id/payment`);
/// layar ini tidak mengklaim sebaliknya.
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
  final _productService = ProductService();

  String _selectedMethod = 'transfer';
  bool _isLoading = false;

  Future<void> _pay() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final response = await _productService.simulatePayment(
        rentalId: widget.rentalId,
        metodePembayaran: _selectedMethod,
      );

      final payment = response?['payment'];
      final paymentStatus =
          payment is Map ? payment['status']?.toString() : null;

      if (!mounted) return;

      setState(() => _isLoading = false);

      if (paymentStatus != 'success') {
        _showMessage('Pembayaran belum berhasil. Silakan coba lagi.');
        return;
      }

      if (widget.clearCartOnSuccess) {
        CartService.instance.clear();
      }

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RentalSuccessScreen(
            rentalId: widget.rentalId,
            totalHarga: widget.totalHarga,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() => _isLoading = false);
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
      appBar: const AppTopBar(title: 'Pembayaran'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          _buildTotalCard(),
          const SizedBox(height: 20),
          Text('Metode Pembayaran', style: AppTheme.titleSection),
          const SizedBox(height: 10),
          for (final method in paymentMethods) ...[
            _MethodTile(
              method: method,
              selected: _selectedMethod == method.value,
              onTap: _isLoading
                  ? null
                  : () => setState(() => _selectedMethod = method.value),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 16),
          AppButton(
            label: 'Bayar ${Formatters.rupiah(widget.totalHarga)}',
            onPressed: _pay,
            isLoading: _isLoading,
          ),
          const SizedBox(height: 12),
          Text(
            'Pembayaran ini disimulasikan untuk keperluan aplikasi. '
            'Tidak ada uang yang benar-benar dipindahkan.',
            textAlign: TextAlign.center,
            style: AppTheme.caption,
          ),
        ],
      ),
    );
  }

  Widget _buildTotalCard() {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              color: AppTheme.accentSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              size: 22,
              color: AppTheme.accentStrong,
            ),
          ),
          const SizedBox(height: 12),
          Text('Total Pembayaran', style: AppTheme.labelSmall),
          const SizedBox(height: 4),
          Text(
            Formatters.rupiah(widget.totalHarga),
            style: AppTheme.bigNumber,
          ),
          const SizedBox(height: 6),
          Text('Penyewaan #${widget.rentalId}', style: AppTheme.caption),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  final PaymentMethod method;
  final bool selected;
  final VoidCallback? onTap;

  const _MethodTile({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: selected ? AppTheme.accentSoft : AppTheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            border: Border.all(
              color: selected ? AppTheme.accentStrong : AppTheme.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: selected ? AppTheme.accentStrong : AppTheme.canvas,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  method.icon,
                  size: 18,
                  color: selected ? AppTheme.white : AppTheme.inkSoft,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(method.title, style: AppTheme.titleCard),
                    const SizedBox(height: 1),
                    Text(method.subtitle, style: AppTheme.caption),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected ? AppTheme.accentStrong : AppTheme.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Catatan kecil di bawah tombol: pembayaran disimulasikan.
