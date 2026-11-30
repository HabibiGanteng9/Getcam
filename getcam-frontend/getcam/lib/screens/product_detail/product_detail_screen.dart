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
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _productService = ProductService();
  final _branchService = BranchService();

  String? _selectedBranchId;

  // Availability check state
  bool _isCheckingAvailability = false;
  String? _availabilityError;
  int? _stokTersedia;
  bool _isAvailable = false;

  // Rental selection state
  String? _tanggalMulai;
  String? _tanggalSelesai;
  int _jumlah = 1;

  // Loading states
  bool _isLoading = false;

  // Date formatters
  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _formatDisplayDate(DateTime date) {
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  void initState() {
    super.initState();
    _selectedBranchId = widget.branchId;
    _initBranch();
  }

  Future<void> _initBranch() async {
    if (_selectedBranchId == null) {
      final branchId = await _branchService.getSelectedBranchId();
      if (mounted) {
        setState(() => _selectedBranchId = branchId);
      }
    }
  }

  /// Format rupiah with thousands separator
  String _formatRupiah(int nilai) {
    final digits = nilai.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return 'Rp ${buffer.toString()}';
  }

  /// Check availability for selected date range
  Future<void> _checkAvailability() async {
    if (_tanggalMulai == null || _tanggalSelesai == null) {
      setState(() {
        _availabilityError = 'Pilih tanggal sewa';
        _stokTersedia = null;
        _isAvailable = false;
      });
      return;
    }

    // Validate dates are in YYYY-MM-DD format and start <= end
    final datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    if (!datePattern.hasMatch(_tanggalMulai!) || !datePattern.hasMatch(_tanggalSelesai!)) {
      setState(() {
        _availabilityError = 'Format tanggal tidak valid (harus YYYY-MM-DD)';
        _stokTersedia = null;
        _isAvailable = false;
      });
      return;
    }

    // Parse dates for comparison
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
        _availabilityError = 'Tanggal mulai harus sebelum tanggal selesai';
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

      setState(() {
        if (availability != null) {
          _stokTersedia = availability['stok_tersedia'] as int?;
          _isAvailable = (_stokTersedia ?? 0) > 0;
        } else {
          _stokTersedia = 0;
          _isAvailable = false;
        }
        _isCheckingAvailability = false;
      });
    } catch (e) {
      setState(() {
        _availabilityError = e.toString();
        _stokTersedia = null;
        _isAvailable = false;
        _isCheckingAvailability = false;
      });
    }
  }

  /// Show date picker for start or end date
  Future<void> _pickDate(BuildContext context, bool isStart) async {
    final initialDate = isStart
        ? DateTime.now().add(const Duration(days: 1))
        : _tanggalMulai != null
            ? DateTime.parse(_tanggalMulai!).add(const Duration(days: 1))
            : DateTime.now().add(const Duration(days: 1));

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      final formatted = _formatDate(picked);
      setState(() {
        if (isStart) {
          _tanggalMulai = formatted;
          // Ensure end date is after start date
          if (_tanggalSelesai != null) {
            final start = DateTime.parse(_tanggalMulai!);
            final end = DateTime.parse(_tanggalSelesai!);
            if (end.isBefore(start)) {
              _tanggalSelesai = null;
            }
          }
        } else {
          _tanggalSelesai = formatted;
          // Ensure end date is after start date
          if (_tanggalMulai != null) {
            final start = DateTime.parse(_tanggalMulai!);
            final end = DateTime.parse(_tanggalSelesai!);
            if (start.isAfter(end)) {
              _tanggalSelesai = _tanggalMulai;
            }
          }
        }
      });
      _checkAvailability();
    }
  }

  /// Add product to rental (navigate to checkout summary)
  void _addToRental() {
    if (_tanggalMulai == null || _tanggalSelesai == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih tanggal sewa terlebih dahulu'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (!_isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_availabilityError ?? 'Produk tidak tersedia'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Calculate total days and harga (matching backend: +1 day)
    final startDate = DateTime.parse(_tanggalMulai!);
    final endDate = DateTime.parse(_tanggalSelesai!);
    final hariSewa = endDate.difference(startDate).inDays + 1; // +1 like backend
    final totalHarga = (widget.product.pricePerDay * hariSewa * _jumlah).round();

    // Show summary dialog
    _showRentalSummary(totalHarga);
  }

  void _showRentalSummary(int totalHarga) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Ringkasan Penyewaan',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Produk: ${widget.product.name}',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Text(
                'Cabang: ${_selectedBranchId != null ? 'Sudah dipilih' : 'Belum dipilih'}',
                style: GoogleFonts.poppins(),
              ),
              const SizedBox(height: 8),
              Text(
                'Tanggal Sewa: ${_formatDisplayDate(DateTime.parse(_tanggalMulai!))} s/d ${_formatDisplayDate(DateTime.parse(_tanggalSelesai!))}',
                style: GoogleFonts.poppins(),
              ),
              const SizedBox(height: 8),
              Text(
                'Jumlah: $_jumlah',
                style: GoogleFonts.poppins(),
              ),
              const SizedBox(height: 8),
              Divider(color: AppTheme.grey, height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Harga',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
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
            onPressed: () => Navigator.pop(context),
            child: Text('Batal', style: GoogleFonts.poppins()),
          ),
          ElevatedButton(
            onPressed: () => _createRental(totalHarga),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text('Lanjut ke Pembayaran', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Future<void> _createRental(int totalHarga) async {
    if (_tanggalMulai == null || _tanggalSelesai == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tanggal sewa belum dipilih'),
          behavior: SnackBarBehavior.floating,
        ),
      );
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
          }
        ],
        tanggalMulai: _tanggalMulai!,
        tanggalSelesai: _tanggalSelesai!,
      );

      // Close dialog and show payment screen
      if (!mounted) return;
      Navigator.pop(context);
      _showPaymentScreen(response);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _availabilityError = e.toString();
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuat penyewaan: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showPaymentScreen(dynamic rentalResponse) {
    // In a full implementation, this would have payment method selection
    // For now, show success and navigate
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Penyewaan berhasil dibuat! ID: ${rentalResponse['id_rental'] ?? ''}',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'Lihat Riwayat',
          onPressed: () {
            // Navigator.pushReplacementNamed(context, '/rentals');
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Build availability check UI if we have a branch
    Widget? availabilityUi;
    if (_selectedBranchId != null) {
      availabilityUi = _buildAvailabilitySection();
    }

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
            // Product image
            Container(
              width: double.infinity,
              height: 200,
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: widget.product.imageUrl != null && widget.product.imageUrl!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        widget.product.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildProductIcon(widget.product.categoryName),
                      ),
                    )
                  : _buildProductIcon(widget.product.categoryName),
            ),
            const SizedBox(height: 24),

            // Product name
            Text(
              widget.product.name,
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 4),

            // Price
            Row(
              children: [
                Text(
                  _formatRupiah(widget.product.pricePerDay.round()),
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.accent,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '/hari',
                  style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.greyDark),
                ),
              ],
            ),
            const SizedBox(height: 4),

            // Category tag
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
            const SizedBox(height: 4),

            // Stock/status info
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
                  Expanded(
                    child: Text(
                      widget.product.available
                          ? 'Tersedia'
                          : 'Stok Habis',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: widget.product.available
                            ? AppTheme.successGreen
                            : AppTheme.errorRed,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Description if available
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
                style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.grey),
              ),
              const SizedBox(height: 24),
            ],

            // Availability check section
            if (availabilityUi != null) ...[
              availabilityUi,
              const SizedBox(height: 24),
            ],

            // Rental form section
            _buildRentalForm(),

            // Action button
            const SizedBox(height: 32),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _addToRental,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      textStyle: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    child: _isCheckingAvailability
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            'Sewa Sekarang',
                            style: TextStyle(fontSize: 14),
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

          // Date range inputs
          _buildDateField('Tanggal Mulai', _tanggalMulai, (date) => _pickDate(context, true)),
          const SizedBox(height: 12),
          _buildDateField('Tanggal Selesai', _tanggalSelesai, (date) => _pickDate(context, false)),

          const SizedBox(height: 16),

          // Check availability button
          _isCheckingAvailability
              ? const Center(child: CircularProgressIndicator())
              : ElevatedButton(
                  onPressed: _checkAvailability,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Cek Ketersediaan'),
                ),

          const SizedBox(height: 16),

          // Availability result
          if (_isCheckingAvailability || _stokTersedia != null) ...[
            if (_isCheckingAvailability) const CircularProgressIndicator()
            else if (_isAvailable)
              _buildAvailabilityResult('Tersedia', AppTheme.successGreen, 'Stok tersedia untuk disewa')
            else
              _buildAvailabilityResult('Tidak Tersedia', AppTheme.errorRed, _availabilityError ?? 'Stok tidak tersedia'),
          ],
        ],
      ),
    );
  }

  Widget _buildDateField(String label, String? date, Function(String) onTap) {
    final formattedDate =
        date != null ? _formatDisplayDate(DateTime.parse(date)) : 'Pilih tanggal';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.greyDark),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: () => onTap(date ?? ''),
          child: AbsorbPointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, color: Color(0xFF94A3B8), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      formattedDate,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: _tanggalMulai != null && _tanggalSelesai != null
                            ? AppTheme.primary
                            : AppTheme.grey,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down_rounded, color: Color(0xFF64748B), size: 20),
                ],
              ),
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
            title.contains('Tersedia') ? Icons.check_circle : Icons.error,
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
                fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.primary),
          ),
          const SizedBox(height: 12),

          // Jumlah (quantity)
          Row(
            children: [
              Text('Jumlah', style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.greyDark)),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  setState(() => _jumlah = _jumlah + 1);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.remove, size: 16, color: Color(0xFF64748B)),
                      const SizedBox(width: 4),
                      Text(
                        _jumlah.toString(),
                        style: GoogleFonts.poppins(
                            fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.primary),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.add, size: 16, color: Color(0xFF64748B)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // User info (if logged in)
          if (widget.user != null) ...[
            Text(
              'Pengguna: ${widget.user!.username}',
              style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.greyDark),
            ),
            const SizedBox(height: 8),
            Text(
              'Email: ${widget.user!.email}',
              style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.greyDark),
            ),
          ],
        ],
      ),
    );
  }
}
