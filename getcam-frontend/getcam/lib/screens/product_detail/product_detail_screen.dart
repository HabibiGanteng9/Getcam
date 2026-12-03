
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../models/product_model.dart';
import '../../models/user_model.dart';
import '../../services/branch_service.dart';
import '../../services/cart_service.dart';
import '../../services/product_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/customer/app_top_bar.dart';
import '../../widgets/customer/product_card.dart';
import '../../widgets/customer/quantity_stepper.dart';
import '../cart/cart_screen.dart';
import '../payment/payment_screen.dart';

/// Detail satu produk: foto, harga, deskripsi, dan formulir sewa.
///
/// Alur tidak berubah dari versi sebelumnya — cek stok lewat
/// `/products/:id/availability`, lalu buat penyewaan lewat `/rentals`.
class ProductDetailScreen extends StatefulWidget {
  final Product product;
  final String? branchId;
  final User? user;

  const ProductDetailScreen({
    super.key,
    required this.product,
    this.branchId,
    this.user,
  });

  @override
  State<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final ProductService _productService = ProductService();
  final BranchService _branchService = BranchService();

  String? _selectedBranchId;
  String? _branchName;

  bool _isCheckingAvailability = false;
  bool _isCreatingRental = false;

  String? _availabilityError;
  int? _stokTersedia;
  bool _isAvailable = false;

  DateTime? _tanggalMulai;
  DateTime? _tanggalSelesai;

  int _jumlah = 1;

  @override
  void initState() {
    super.initState();
    _selectedBranchId = widget.branchId;
    _initBranch();
  }

  Future<void> _initBranch() async {
    _selectedBranchId ??= await _branchService.getSelectedBranchId();

    final name = await _branchService.getSelectedBranchName();

    if (!mounted) return;

    setState(() {
      _branchName = name;
    });
  }

  int get _durasiHari {
    final mulai = _tanggalMulai;
    final selesai = _tanggalSelesai;

    if (mulai == null || selesai == null) return 0;

    return Formatters.durasiHari(mulai, selesai);
  }

  double get _totalHarga =>
      widget.product.pricePerDay * _durasiHari * _jumlah;

  Future<void> _checkAvailability() async {
    final branchId = _selectedBranchId;

    if (branchId == null || branchId.isEmpty) {
      setState(() {
        _availabilityError = 'Pilih cabang terlebih dahulu';
        _stokTersedia = null;
        _isAvailable = false;
      });
      return;
    }

    final mulai = _tanggalMulai;
    final selesai = _tanggalSelesai;

    if (mulai == null || selesai == null) {
      setState(() {
        _availabilityError = 'Pilih tanggal sewa';
        _stokTersedia = null;
        _isAvailable = false;
      });
      return;
    }

    if (mulai.isAfter(selesai)) {
      setState(() {
        _availabilityError =
            'Tanggal mulai tidak boleh setelah tanggal selesai';
        _stokTersedia = null;
        _isAvailable = false;
      });
      return;
    }

    setState(() {
      _isCheckingAvailability = true;
      _availabilityError = null;
      _stokTersedia = null;
      _isAvailable = false;
    });

    try {
      final availability =
          await _productService.checkProductAvailability(
        productId: widget.product.id,
        branchId: branchId,
        tanggalMulai: Formatters.tanggalApi(mulai),
        tanggalSelesai: Formatters.tanggalApi(selesai),
      );

      // `checkProductAvailability` sudah mengembalikan objek produk, tetapi
      // tetap ditangani bila suatu saat dibungkus lagi.
      final productData = availability?['product'];
      final stockData = productData is Map
          ? productData['stok_tersedia']
          : availability?['stok_tersedia'];

      final stock = Formatters.toInt(stockData);

      if (!mounted) return;

      setState(() {
        _stokTersedia = stock;
        _isAvailable = stock > 0;
        _isCheckingAvailability = false;

        if (!_isAvailable) {
          _availabilityError = 'Stok tidak tersedia untuk tanggal tersebut';
          _jumlah = 1;
        } else if (_jumlah > stock) {
          _jumlah = stock;
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _availabilityError = e.toString().replaceFirst('Exception: ', '');
        _stokTersedia = null;
        _isAvailable = false;
        _isCheckingAvailability = false;
      });
    }
  }

  Future<void> _pickDate(bool isStart) async {
    final today = DateTime.now();
    final tomorrow = today.add(const Duration(days: 1));

    final firstDate = isStart ? today : (_tanggalMulai ?? today);
    final initialDate = isStart
        ? tomorrow
        : (_tanggalMulai ?? today).add(const Duration(days: 1));

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(firstDate) ? firstDate : initialDate,
      firstDate: firstDate,
      lastDate: today.add(const Duration(days: 365)),
      helpText: isStart ? 'Pilih tanggal mulai' : 'Pilih tanggal selesai',
    );

    if (picked == null || !mounted) return;

    setState(() {
      if (isStart) {
        _tanggalMulai = picked;

        if (_tanggalSelesai != null && _tanggalSelesai!.isBefore(picked)) {
          _tanggalSelesai = null;
        }
      } else {
        _tanggalSelesai = picked;
      }

      _isAvailable = false;
      _stokTersedia = null;
      _availabilityError = null;
    });

    if (_tanggalMulai != null && _tanggalSelesai != null) {
      await _checkAvailability();
    }

    setState(() {
      _jumlah = newQuantity;
      _isAvailable =
          _stokTersedia != null && _stokTersedia! >= _jumlah;
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _startRental() async {
    if (_selectedBranchId == null || _selectedBranchId!.isEmpty) {
      _showMessage('Pilih cabang terlebih dahulu');
      return;
    }

    if (_tanggalMulai == null || _tanggalSelesai == null) {
      _showMessage('Pilih tanggal sewa terlebih dahulu');
      return;
    }

    if (_isCheckingAvailability) {
      _showMessage('Sedang mengecek ketersediaan stok');
      return;
    }

    if (!_isAvailable || (_stokTersedia ?? 0) < _jumlah) {
      _showMessage(_availabilityError ?? 'Stok produk tidak mencukupi');
      return;
    }

    setState(() => _isCreatingRental = true);

    try {
      final response = await _productService.createRental(
        branchId: _selectedBranchId!,
        tanggalMulai: Formatters.tanggalApi(_tanggalMulai!),
        tanggalSelesai: Formatters.tanggalApi(_tanggalSelesai!),
        products: [
          {'product_id': widget.product.id, 'jumlah': _jumlah},
        ],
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

      setState(() => _isCreatingRental = false);

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            rentalId: rentalId,
            totalHarga: totalHarga > 0 ? totalHarga : _totalHarga,
            clearCartOnSuccess: false,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _isCreatingRental = false);
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _addToCart() {
    if (_selectedBranchId == null || _selectedBranchId!.isEmpty) {
      _showMessage('Pilih cabang terlebih dahulu');
      return;
    }

    CartService.instance.addProduct(
      widget.product,
      _selectedBranchId!,
      quantity: _jumlah,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CartScreen(branchId: _selectedBranchId!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppTopBar(
        title: 'Detail Produk',
        subtitle: widget.product.categoryName,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          _buildHero(),
          const SizedBox(height: 16),
          _buildTitleBlock(),
          const SizedBox(height: 16),
          _buildAvailabilityCard(),
          const SizedBox(height: 12),
          _buildRentalCard(),
          if (widget.product.description != null &&
              widget.product.description!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildDescriptionCard(),
          ],
          const SizedBox(height: 20),
          AppButton(
            label: 'Sewa Sekarang',
            onPressed: _startRental,
            isLoading: _isCreatingRental,
          ),
          const SizedBox(height: 10),
          AppButton.secondary(
            label: 'Tambah ke Keranjang',
            icon: Icons.shopping_bag_outlined,
            onPressed: _addToCart,
          ),
        ],
      ),
    );
  }

  Widget _buildHero() {
    final category = widget.product.categoryName;
    final tint = CategoryVisual.color(category);

    final fallback = Center(
      child: Icon(
        CategoryVisual.icon(category),
        size: 56,
        color: tint,
      ),
    );

    final imageUrl = widget.product.imageUrl;

    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        child: ColoredBox(
          color: tint.withValues(alpha: 0.08),
          child: imageUrl == null || imageUrl.isEmpty
              ? fallback
              : Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildTitleBlock() {
    final available = widget.product.available;
    final tone = available ? AppTheme.successGreen : AppTheme.errorRed;
    final toneSoft = available ? AppTheme.successSoft : AppTheme.dangerSoft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                widget.product.name,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                  color: AppTheme.ink,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: toneSoft,
                borderRadius: BorderRadius.circular(AppTheme.radiusBadge),
              ),
              child: Text(
                available ? 'Tersedia' : 'Stok habis',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: tone,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              Formatters.rupiah(widget.product.pricePerDay),
              style: AppTheme.price.copyWith(color: AppTheme.accentStrong),
            ),
            Text(' /hari', style: AppTheme.caption),
            const Spacer(),
            Text(
              'Stok ${widget.product.stock}',
              style: AppTheme.caption,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAvailabilityCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tanggal Sewa', style: AppTheme.titleSection),
          const SizedBox(height: 4),
          Text(
            'Ketersediaan dihitung per tanggal, bukan dari stok gudang.',
            style: AppTheme.caption,
          ),
          const SizedBox(height: 14),
          DateFieldTile(
            label: 'Mulai',
            value: _tanggalMulai == null
                ? null
                : Formatters.tanggalSingkat(_tanggalMulai),
            onTap: () => _pickDate(true),
          ),

          const SizedBox(height: 12),
          DateFieldTile(
            label: 'Selesai',
            value: _tanggalSelesai == null
                ? null
                : Formatters.tanggalSingkat(_tanggalSelesai),
            onTap: () => _pickDate(false),
          ),
          if (_durasiHari > 0) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 15,
                  color: AppTheme.muted,
                ),
                const SizedBox(width: 6),
                Text(
                  '$_durasiHari hari · '
                  '${_branchName ?? 'cabang terpilih'}',
                  style: AppTheme.caption,
                ),
              ],
            ),
          ],
          if (_isCheckingAvailability) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text('Mengecek stok...', style: AppTheme.caption),
              ],
            ),
          ] else if (_availabilityError != null) ...[
            const SizedBox(height: 12),
            _buildNotice(
              icon: Icons.error_outline_rounded,
              color: AppTheme.errorRed,
              background: AppTheme.dangerSoft,
              message: _availabilityError!,
            ),
          ] else if (_isAvailable) ...[
            const SizedBox(height: 12),
            _buildNotice(
              icon: Icons.check_circle_outline_rounded,
              color: AppTheme.successGreen,
              background: AppTheme.successSoft,
              message: 'Tersedia $_stokTersedia unit untuk tanggal ini.',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNotice({
    required IconData icon,
    required Color color,
    required Color background,
    required String message,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.poppins(fontSize: 11.5, color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRentalCard() {
    final maxQuantity = _stokTersedia ?? widget.product.stock;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Jumlah', style: AppTheme.titleSection),
              ),
              QuantityStepper(
                value: _jumlah,
                max: maxQuantity < 1 ? 1 : maxQuantity,
                onChanged: maxQuantity < 1
                    ? null
                    : (value) => setState(() => _jumlah = value),
              ),
              IconButton(
                onPressed: _stokTersedia != null &&
                        _jumlah < _stokTersedia!
                    ? () => _changeQuantity(1)
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          if (_durasiHari > 0) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppTheme.line),
            const SizedBox(height: 10),
            AppInfoRow(
              label: 'Harga harian',
              value: Formatters.rupiah(widget.product.pricePerDay),
            ),
            AppInfoRow(
              label: 'Durasi',
              value: '$_durasiHari hari',
            ),
            AppInfoRow(
              label: 'Jumlah',
              value: '$_jumlah unit',
            ),
            const Divider(height: 17, color: AppTheme.line),
            AppInfoRow(
              label: 'Total',
              value: Formatters.rupiah(_totalHarga),
              strong: true,
              valueColor: AppTheme.accentStrong,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDescriptionCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Deskripsi', style: AppTheme.titleSection),
          const SizedBox(height: 8),
          Text(
            widget.product.description!,
            style: AppTheme.body.copyWith(height: 1.65),
          ),
        ],
      ),
    );
  }
}
