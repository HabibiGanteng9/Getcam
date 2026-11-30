
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/product_model.dart';
import '../../services/product_service.dart';
import '../../services/branch_service.dart';
import '../../config/theme.dart';
import '../../models/user_model.dart';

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

  String? _tanggalMulai;
  String? _tanggalSelesai;

  int _jumlah = 1;
  int? _stokTersedia;

  bool _isCheckingAvailability = false;
  bool _isAvailable = false;
  bool _isLoading = false;

  String? _availabilityError;

  @override
  void initState() {
    super.initState();
    _selectedBranchId = widget.branchId;
    _initBranch();
  }

  Future<void> _initBranch() async {
    if (_selectedBranchId == null) {
      final branchId = await _branchService.getSelectedBranchId();

      if (!mounted) return;

      setState(() {
        _selectedBranchId = branchId;
      });
    }
  }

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

  String _formatRupiah(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    return 'Rp ${buffer.toString()}';
  }

  Future<void> _pickDate(bool isStart) async {
    final today = DateTime.now();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);

    final startDate = _tanggalMulai != null
        ? DateTime.parse(_tanggalMulai!)
        : tomorrow;

    final initialDate = isStart
        ? (DateTime.tryParse(_tanggalMulai ?? '') ?? tomorrow)
        : (DateTime.tryParse(_tanggalSelesai ?? '') ?? startDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: isStart ? tomorrow : startDate,
      lastDate: today.add(const Duration(days: 365)),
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

      _stokTersedia = null;
      _isAvailable = false;
      _availabilityError = null;
    });

    if (_tanggalMulai != null && _tanggalSelesai != null) {
      await _checkAvailability();
    }
  }

  Future<void> _checkAvailability() async {
    if (_selectedBranchId == null) {
      setState(() {
        _availabilityError = 'Pilih cabang terlebih dahulu';
        _stokTersedia = null;
        _isAvailable = false;
      });
      return;
    }

    if (_tanggalMulai == null || _tanggalSelesai == null) {
      setState(() {
        _availabilityError = 'Pilih tanggal sewa terlebih dahulu';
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
        _availabilityError = 'Tanggal mulai tidak boleh setelah tanggal selesai';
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
        branchId: _selectedBranchId!,
        tanggalMulai: _tanggalMulai!,
        tanggalSelesai: _tanggalSelesai!,
      );

      final stock = availability?['stok_tersedia'];

      final availableStock = stock is num
          ? stock.toInt()
          : int.tryParse(stock?.toString() ?? '') ?? 0;

      if (!mounted) return;

      setState(() {
        _stokTersedia = availableStock;
        _isAvailable = availableStock >= _jumlah && availableStock > 0;
        _isCheckingAvailability = false;

        if (availableStock == 0) {
          _availabilityError =
              'Stok tidak tersedia pada tanggal tersebut';
        } else if (availableStock < _jumlah) {
          _availabilityError =
              'Stok tersedia hanya $availableStock barang';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _availabilityError = e.toString();
        _stokTersedia = null;
        _isAvailable = false;
        _isCheckingAvailability = false;
      });
    }
  }

  void _changeQuantity(int value) {
    final newQuantity = _jumlah + value;

    if (newQuantity < 1) return;

    if (_stokTersedia != null && newQuantity > _stokTersedia!) {
      return;
    }

    setState(() {
      _jumlah = newQuantity;
      _isAvailable =
          _stokTersedia != null && _stokTersedia! >= _jumlah;
    });
  }

  void _addToRental() {
    if (_selectedBranchId == null) {
      _showMessage('Pilih cabang terlebih dahulu');
      return;
    }

    if (_tanggalMulai == null || _tanggalSelesai == null) {
      _showMessage('Pilih tanggal sewa terlebih dahulu');
      return;
    }

    if (_isCheckingAvailability) return;

    if (_stokTersedia == null || !_isAvailable) {
      _showMessage(
        _availabilityError ?? 'Silakan cek ketersediaan stok',
      );
      return;
    }

    if (_jumlah > _stokTersedia!) {
      _showMessage('Stok tidak mencukupi');
      return;
    }

    final startDate = DateTime.parse(_tanggalMulai!);
    final endDate = DateTime.parse(_tanggalSelesai!);

    final hariSewa = endDate.difference(startDate).inDays + 1;

    final totalHarga =
        (widget.product.pricePerDay * hariSewa * _jumlah).round();

    _showRentalSummary(totalHarga);
  }

  void _showRentalSummary(int totalHarga) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Ringkasan Penyewaan',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _summaryText('Produk', widget.product.name),
                const SizedBox(height: 8),
                _summaryText('Jumlah', '$_jumlah'),
                const SizedBox(height: 8),
                _summaryText(
                  'Cabang',
                  'Cabang ID $_selectedBranchId',
                ),
                const SizedBox(height: 8),
                _summaryText(
                  'Tanggal Mulai',
                  _formatDisplayDate(
                    DateTime.parse(_tanggalMulai!),
                  ),
                ),
                const SizedBox(height: 8),
                _summaryText(
                  'Tanggal Selesai',
                  _formatDisplayDate(
                    DateTime.parse(_tanggalSelesai!),
                  ),
                ),
                const SizedBox(height: 16),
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
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Batal',
                style: GoogleFonts.poppins(),
              ),
            ),
            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () => _createRental(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
              ),
              child: Text(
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
  }

  Widget _summaryText(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            color: AppTheme.grey,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Future<void> _createRental() async {
    if (_tanggalMulai == null ||
        _tanggalSelesai == null ||
        _selectedBranchId == null) {
      _showMessage('Data penyewaan belum lengkap');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await _productService.createRental(
        branchId: _selectedBranchId!,
        products: [
          {
            'product_id': widget.product.id,
            'jumlah': _jumlah,
          },
        ],
        tanggalMulai: _tanggalMulai!,
        tanggalSelesai: _tanggalSelesai!,
      );

      if (!mounted) return;

      Navigator.pop(context);
      _showPaymentScreen(response);
    } catch (e) {
      if (!mounted) return;

      _showMessage('Gagal membuat penyewaan: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showPaymentScreen(dynamic response) {
    final rentalId = response is Map
        ? response['id_rental'] ?? ''
        : '';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Penyewaan berhasil dibuat! ID: $rentalId',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.product.name,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
          ),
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
              child: widget.product.imageUrl != null &&
                      widget.product.imageUrl!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        widget.product.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _buildProductIcon(),
                      ),
                    )
                  : _buildProductIcon(),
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
                  _formatRupiah(
                    widget.product.pricePerDay.round(),
                  ),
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
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 4,
              ),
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

            const SizedBox(height: 16),

            _buildStockStatus(),

            const SizedBox(height: 24),

            if (widget.product.description != null &&
                widget.product.description!.isNotEmpty) ...[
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
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppTheme.grey,
                ),
              ),
              const SizedBox(height: 24),
            ],

            _buildAvailabilitySection(),

            const SizedBox(height: 24),

            _buildRentalForm(),

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ||
                        _isCheckingAvailability ||
                        !_isAvailable
                    ? null
                    : _addToRental,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppTheme.grey,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  _isCheckingAvailability
                      ? 'Memeriksa Stok...'
                      : 'Sewa Sekarang',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStockStatus() {
    final available = _stokTersedia != null
        ? _stokTersedia! > 0
        : widget.product.available;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: available
            ? AppTheme.successGreen.withValues(alpha: 0.1)
            : AppTheme.errorRed.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: available
              ? AppTheme.successGreen
              : AppTheme.errorRed,
        ),
      ),
      child: Row(
        children: [
          Icon(
            available
                ? Icons.inventory_rounded
                : Icons.inventory_2_outlined,
            size: 16,
            color: available
                ? AppTheme.successGreen
                : AppTheme.errorRed,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _stokTersedia != null
                  ? 'Stok tersedia: $_stokTersedia'
                  : available
                      ? 'Stok tersedia'
                      : 'Stok habis',
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: available
                    ? AppTheme.successGreen
                    : AppTheme.errorRed,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailabilitySection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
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
              onPressed: _isCheckingAvailability
                  ? null
                  : _checkAvailability,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                _isCheckingAvailability
                    ? 'Memeriksa...'
                    : 'Cek Ketersediaan',
              ),
            ),
          ),

          if (_availabilityError != null) ...[
            const SizedBox(height: 12),
            _buildAvailabilityResult(
              _availabilityError!,
              AppTheme.errorRed,
            ),
          ],

          if (_isAvailable && _stokTersedia != null) ...[
            const SizedBox(height: 12),
            _buildAvailabilityResult(
              'Stok tersedia: $_stokTersedia barang',
              AppTheme.successGreen,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDateField(
    String label,
    String? date,
    VoidCallback onTap,
  ) {
    final formattedDate = date != null
        ? _formatDisplayDate(DateTime.parse(date))
        : 'Pilih tanggal';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: AppTheme.greyDark,
          ),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFE2E8F0),
              ),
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
                      color: date != null
                          ? AppTheme.primary
                          : AppTheme.grey,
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

  Widget _buildAvailabilityResult(
    String message,
    Color color,
  ) {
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
            color == AppTheme.successGreen
                ? Icons.check_circle
                : Icons.error,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductIcon() {
    IconData icon;
    Color color;

    switch (widget.product.categoryName.toLowerCase()) {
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

    return Icon(
      icon,
      color: color,
      size: 48,
    );
  }

  Widget _buildRentalForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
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
                onPressed: _jumlah > 1
                    ? () => _changeQuantity(-1)
                    : null,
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
                onPressed: _stokTersedia != null &&
                        _jumlah < _stokTersedia!
                    ? () => _changeQuantity(1)
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),

          if (_stokTersedia == null)
            Text(
              'Cek ketersediaan untuk menentukan jumlah maksimal',
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: AppTheme.grey,
              ),
            ),

          const SizedBox(height: 16),

          if (widget.user != null) ...[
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
