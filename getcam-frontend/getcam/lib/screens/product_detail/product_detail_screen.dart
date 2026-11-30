import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/product_model.dart';
import '../../models/user_model.dart';
import '../../services/product_service.dart';
import '../../services/branch_service.dart';
import '../../services/cart_service.dart';
import '../../config/theme.dart';
import '../cart/cart_screen.dart';
import '../payment/payment_screen.dart';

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
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _productService = ProductService();
  final _branchService = BranchService();

  String? _selectedBranchId;

  bool _isCheckingAvailability = false;
  bool _isLoading = false;

  String? _availabilityError;
  int? _stokTersedia;
  bool _isAvailable = false;

  String? _tanggalMulai;
  String? _tanggalSelesai;

  int _jumlah = 1;

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  String _formatDisplayDate(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  void initState() {
    super.initState();
    _selectedBranchId = widget.branchId;
    _initBranch();
  }

  Future<void> _initBranch() async {
    if (_selectedBranchId != null) return;

    final branchId = await _branchService.getSelectedBranchId();

    if (!mounted) return;

    setState(() {
      _selectedBranchId = branchId;
    });
  }

  String _formatRupiah(num nilai) {
    final digits = nilai.round().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    return 'Rp $buffer';
  }

  Future<void> _checkAvailability() async {
    if (_selectedBranchId == null || _selectedBranchId!.isEmpty) {
      setState(() {
        _availabilityError = 'Pilih cabang terlebih dahulu';
        _stokTersedia = null;
        _isAvailable = false;
        _isCheckingAvailability = false;
      });
      return;
    }

    if (_tanggalMulai == null || _tanggalSelesai == null) {
      setState(() {
        _availabilityError = 'Pilih tanggal sewa';
        _stokTersedia = null;
        _isAvailable = false;
      });
      return;
    }

    final startDate = DateTime.tryParse(_tanggalMulai!);
    final endDate = DateTime.tryParse(_tanggalSelesai!);

    if (startDate == null || endDate == null) {
      setState(() {
        _availabilityError = 'Format tanggal tidak valid';
        _stokTersedia = null;
        _isAvailable = false;
      });
      return;
    }

    if (startDate.isAfter(endDate)) {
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
      final availability = await _productService.checkProductAvailability(
        productId: widget.product.id,
        branchId: _selectedBranchId!,
        tanggalMulai: _tanggalMulai!,
        tanggalSelesai: _tanggalSelesai!,
      );

      // Mendukung response yang sudah di-unwrapped maupun masih
      // memiliki pembungkus { product: {...} }.
      final productData = availability?['product'];
      final stockData = productData is Map
          ? productData['stok_tersedia']
          : availability?['stok_tersedia'];

      final stock = _toInt(stockData);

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
    final tomorrow = DateTime.now().add(const Duration(days: 1));

    final initialDate = isStart
        ? tomorrow
        : _tanggalMulai != null
        ? DateTime.parse(_tanggalMulai!).add(const Duration(days: 1))
        : tomorrow;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked == null || !mounted) return;

    setState(() {
      if (isStart) {
        _tanggalMulai = _formatDate(picked);

        if (_tanggalSelesai != null) {
          final end = DateTime.parse(_tanggalSelesai!);
          if (end.isBefore(picked)) {
            _tanggalSelesai = null;
          }
        }
      } else {
        _tanggalSelesai = _formatDate(picked);
      }

      _isAvailable = false;
      _stokTersedia = null;
    });

    await _checkAvailability();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _addToRental() {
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

    final startDate = DateTime.parse(_tanggalMulai!);
    final endDate = DateTime.parse(_tanggalSelesai!);
    final rentalDays = endDate.difference(startDate).inDays + 1;

    final totalHarga = (widget.product.pricePerDay * rentalDays * _jumlah)
        .round();

    _showRentalSummary(totalHarga);
  }

  void _showRentalSummary(int totalHarga) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'Ringkasan Penyewaan',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _summaryText('Produk', widget.product.name),
                    const SizedBox(height: 8),
                    _summaryText('Cabang', _selectedBranchId ?? '-'),
                    const SizedBox(height: 8),
                    _summaryText(
                      'Tanggal Sewa',
                      '${_formatDisplayDate(DateTime.parse(_tanggalMulai!))} '
                          's/d ${_formatDisplayDate(DateTime.parse(_tanggalSelesai!))}',
                    ),
                    const SizedBox(height: 8),
                    _summaryText('Jumlah', '$_jumlah'),
                    const SizedBox(height: 8),
                    Divider(color: AppTheme.grey),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total Harga',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          _formatRupiah(totalHarga),
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.accent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: Text('Batal', style: GoogleFonts.poppins()),
                ),
                ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : () async {
                          setDialogState(() {});
                          await _createRental(totalHarga);
                          if (mounted) {
                            setDialogState(() {});
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Lanjut ke Pembayaran',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _summaryText(String title, String value) {
    return Text('$title: $value', style: GoogleFonts.poppins(fontSize: 13));
  }

  Future<void> _createRental(int fallbackTotal) async {
    if (_isLoading) return;

    if (_selectedBranchId == null || _selectedBranchId!.isEmpty) {
      _showMessage('Pilih cabang terlebih dahulu');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await _productService.createRental(
        branchId: _selectedBranchId!,
        tanggalMulai: _tanggalMulai!,
        tanggalSelesai: _tanggalSelesai!,
        products: [
          {'product_id': widget.product.id, 'jumlah': _jumlah},
        ],
      );

      final rental = response?['rental'];

      if (rental is! Map) {
        throw Exception('Data penyewaan dari server tidak valid');
      }

      final rentalId = _toInt(rental['id_rental']);
      final totalHarga = _toDouble(rental['total_harga']);

      if (rentalId <= 0) {
        throw Exception('ID penyewaan tidak ditemukan');
      }

      if (!mounted) return;

      setState(() => _isLoading = false);

      Navigator.pop(context);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            rentalId: rentalId,
            totalHarga: totalHarga > 0 ? totalHarga : fallbackTotal.toDouble(),
            clearCartOnSuccess: false,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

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

    _showMessage('Produk berhasil ditambahkan ke keranjang');

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CartScreen(branchId: _selectedBranchId!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.product.name,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppTheme.primary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              height: 200,
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child:
                  widget.product.imageUrl != null &&
                      widget.product.imageUrl!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        widget.product.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            _buildProductIcon(widget.product.categoryName),
                      ),
                    )
                  : _buildProductIcon(widget.product.categoryName),
            ),
            const SizedBox(height: 24),

            Text(
              widget.product.name,
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 4),

            Row(
              children: [
                Text(
                  _formatRupiah(widget.product.pricePerDay),
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.accent,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '/hari',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppTheme.greyDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Kategori: ${widget.product.categoryName}',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.accent,
                ),
              ),
            ),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: widget.product.available
                    ? AppTheme.successGreen.withValues(alpha: 0.1)
                    : AppTheme.errorRed.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: widget.product.available
                      ? AppTheme.successGreen
                      : AppTheme.errorRed,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    widget.product.available
                        ? Icons.inventory_rounded
                        : Icons.inventory_2_outlined,
                    size: 16,
                    color: widget.product.available
                        ? AppTheme.successGreen
                        : AppTheme.errorRed,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.product.available ? 'Tersedia' : 'Stok Habis',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: widget.product.available
                          ? AppTheme.successGreen
                          : AppTheme.errorRed,
                    ),
                  ),
                ],
              ),
            ),

            if (widget.product.description != null &&
                widget.product.description!.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                'Deskripsi',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.product.description!,
                style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.grey),
              ),
            ],

            const SizedBox(height: 24),
            if (_selectedBranchId != null) _buildAvailabilitySection(),

            const SizedBox(height: 24),
            _buildRentalForm(),

            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading || _isCheckingAvailability
                    ? null
                    : _addToRental,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Sewa Sekarang',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _addToCart,
                icon: const Icon(Icons.shopping_cart_outlined),
                label: Text(
                  'Tambah ke Keranjang',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.accent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(color: AppTheme.accent),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailabilitySection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cek Ketersediaan Stok',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 12),

          _buildDateField(
            'Tanggal Mulai',
            _tanggalMulai,
            () => _pickDate(true),
          ),
          const SizedBox(height: 12),
          _buildDateField(
            'Tanggal Selesai',
            _tanggalSelesai,
            () => _pickDate(false),
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isCheckingAvailability ? null : _checkAvailability,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: _isCheckingAvailability
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Cek Ketersediaan'),
            ),
          ),

          if (_availabilityError != null || _stokTersedia != null) ...[
            const SizedBox(height: 16),
            _buildAvailabilityResult(
              _isAvailable ? 'Tersedia' : 'Tidak Tersedia',
              _isAvailable ? AppTheme.successGreen : AppTheme.errorRed,
              _isAvailable
                  ? 'Stok tersedia: $_stokTersedia'
                  : _availabilityError ?? 'Stok tidak tersedia',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDateField(String label, String? date, VoidCallback onTap) {
    final formattedDate = date != null
        ? _formatDisplayDate(DateTime.parse(date))
        : 'Pilih tanggal';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.greyDark),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  color: Color(0xFF94A3B8),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    formattedDate,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: date != null ? AppTheme.primary : AppTheme.grey,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_drop_down_rounded,
                  color: Color(0xFF64748B),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAvailabilityResult(String title, Color color, String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color),
      ),
      child: Row(
        children: [
          Icon(
            title == 'Tersedia' ? Icons.check_circle : Icons.error,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.poppins(fontSize: 12, color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductIcon(String categoryName) {
    IconData icon;
    Color color;

    switch (categoryName.toLowerCase()) {
      case 'kamera':
        icon = Icons.photo_camera_rounded;
        color = AppTheme.accent;
        break;
      case 'lensa':
        icon = Icons.camera_rounded;
        color = const Color(0xFF8B5CF6);
        break;
      case 'stabilizer':
        icon = Icons.videocam_rounded;
        color = const Color(0xFF10B981);
        break;
      case 'audio':
        icon = Icons.mic_rounded;
        color = AppTheme.errorRed;
        break;
      case 'drone':
        icon = Icons.flight_rounded;
        color = const Color(0xFF06B6D4);
        break;
      case 'lighting':
        icon = Icons.light_mode_rounded;
        color = const Color(0xFFF59E0B);
        break;
      default:
        icon = Icons.inventory_rounded;
        color = AppTheme.greyDark;
    }

    return Icon(icon, color: color, size: 48);
  }

  Widget _buildRentalForm() {
    final maxQuantity = _stokTersedia ?? widget.product.stock;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Detail Penyewaan',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Text(
                'Jumlah',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppTheme.greyDark,
                ),
              ),
              const Spacer(),

              IconButton(
                onPressed: _jumlah > 1 ? () => setState(() => _jumlah--) : null,
                icon: const Icon(Icons.remove),
              ),

              Text(
                '$_jumlah',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primary,
                ),
              ),

              IconButton(
                onPressed: _jumlah < maxQuantity
                    ? () => setState(() => _jumlah++)
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),

          if (_stokTersedia != null)
            Text(
              'Stok tersedia: $_stokTersedia',
              style: GoogleFonts.poppins(fontSize: 11, color: AppTheme.grey),
            ),

          if (widget.user != null) ...[
            const SizedBox(height: 16),
            Text(
              'Pengguna: ${widget.user!.username}',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppTheme.greyDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Email: ${widget.user!.email}',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppTheme.greyDark,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
