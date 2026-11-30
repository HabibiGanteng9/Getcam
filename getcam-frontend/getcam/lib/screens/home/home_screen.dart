import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/user_model.dart';
import '../../models/product_model.dart';
import '../../services/auth_service.dart';
import '../../services/branch_service.dart';
import '../../services/product_service.dart';
import '../../config/theme.dart';
import '../auth/login_screen.dart';
import '../product_detail/product_detail_screen.dart';
import '../../services/cart_service.dart';
import '../cart/cart_screen.dart';

class HomeScreen extends StatefulWidget {
  final User user;

  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final _authService = AuthService();
  final _branchService = BranchService();
  final _productService = ProductService();

  String? _selectedBranchId;
  String? _selectedBranchName;

  // Product state from API
  List<Product> _products = [];
  bool _isLoadingProducts = false;
  String? _productsError;

  // Catalog filter state
  String _catalogSearchQuery = '';
  String _catalogSelectedCategory = 'Semua';

  @override
  void initState() {
    super.initState();
    _loadSavedBranch();
  }

  Future<void> _loadSavedBranch() async {
    final branchId = await _branchService.getSelectedBranchId();
    final branchName = await _branchService.getSelectedBranchName();
    if (!mounted) return;
    setState(() {
      _selectedBranchId = branchId;
      _selectedBranchName = branchName;
    });
    await _loadProducts();
  }

  Future<void> _loadProducts() async {
    if (_selectedBranchId == null) {
      if (!mounted) return;
      setState(() {
        _products = [];
        _isLoadingProducts = false;
        _productsError = null;
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _isLoadingProducts = true;
      _productsError = null;
    });
    try {
      final products = await _productService.getProducts(
        branchId: _selectedBranchId!,
      );
      if (!mounted) return;
      setState(() {
        _products = products;
        _isLoadingProducts = false;
        // Reset filter if the selected category no longer exists
        if (_catalogSelectedCategory != 'Semua' &&
            !products.any((p) => p.categoryName.toLowerCase() == _catalogSelectedCategory.toLowerCase())) {
          _catalogSelectedCategory = 'Semua';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _productsError = e.toString();
        _isLoadingProducts = false;
      });
    }
  }

  Future<void> _showBranchSelector() async {
    final branches = await _branchService.getBranches();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _BranchSelectorSheet(
        branches: branches,
        selectedBranchId: _selectedBranchId,
        onSelected: (branch) async {
          final messenger = ScaffoldMessenger.of(context);
          final navigator = Navigator.of(context);
          final branchName = branch['nama_cabang'] as String;
          final branchId = branch['id_branch'].toString();
          await _branchService.saveSelectedBranch(branchId, branchName);
          if (!mounted) return;
          setState(() {
            _selectedBranchId = branchId;
            _selectedBranchName = branchName;
            _catalogSearchQuery = '';
            _catalogSelectedCategory = 'Semua';
          });
          navigator.pop();
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                'Cabang dipilih: $branchName',
                style: GoogleFonts.poppins(),
              ),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
          await _loadProducts();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            _buildHomeTab(),
            _buildCatalogTab(),
            _buildRentalsTab(),
            _buildProfileTab(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ==================== HOME TAB ====================
  Widget _buildHomeTab() {
    return RefreshIndicator(
      color: AppTheme.accent,
      onRefresh: _loadSavedBranch,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            _buildSearchBar(),
            const SizedBox(height: 20),
            _buildPromoBanner(),
            const SizedBox(height: 24),
            if (_selectedBranchId == null) _buildEmptyBranchState() else ...[
              _buildCategorySection(),
              const SizedBox(height: 24),
              _buildRecommendationSection(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
  return Row(
    children: [
      // Logo
      Text(
        'GETCAM',
        style: GoogleFonts.poppins(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: AppTheme.primary,
          letterSpacing: 0.5,
        ),
      ),

      const SizedBox(width: 12),

      // Branch selector
      Expanded(
        child: GestureDetector(
          onTap: _showBranchSelector,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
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
                  Icons.location_on_outlined,
                  size: 18,
                  color: Color(0xFF3B82F6),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _selectedBranchName ?? 'Pilih Cabang',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _selectedBranchName != null
                          ? AppTheme.primary
                          : AppTheme.greyDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: Color(0xFF64748B),
                ),
              ],
            ),
          ),
        ),
      ),

      const SizedBox(width: 8),

      // Cart button
      AnimatedBuilder(
        animation: CartService.instance,
        builder: (context, child) {
          final totalItems = CartService.instance.totalItems;

          return IconButton(
            onPressed: () {
              if (_selectedBranchId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pilih cabang terlebih dahulu'),
                  ),
                );
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CartScreen(
                    branchId: _selectedBranchId!,
                  ),
                ),
              );
            },
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.shopping_cart_outlined,
                  size: 26,
                  color: AppTheme.primary,
                ),
                if (totalItems > 0)
                  Positioned(
                    right: -8,
                    top: -8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        totalItems > 99 ? '99+' : '$totalItems',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),

      // Profile
      CircleAvatar(
        radius: 20,
        backgroundColor: AppTheme.accent.withValues(alpha: 0.12),
        child: Text(
          widget.user.username.isNotEmpty
              ? widget.user.username[0].toUpperCase()
              : 'U',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.accent,
          ),
        ),
      ),
    ],
  );
}

  Widget _buildSearchBar() {
    return GestureDetector(
      onTap: () {
        if (_selectedBranchId == null) {
          _promptSelectBranch();
        } else {
          setState(() => _selectedIndex = 1);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: Color(0xFF94A3B8), size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Cari kamera, lensa, dan perlengkapan...',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppTheme.grey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPromoBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF101B2D), Color(0xFF1C2D45)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'GETCAM RENTAL',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF93C5FD),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Capture Every\nMoment',
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sewa perlengkapan fotografi dengan mudah',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFFCBD5E1),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    if (_selectedBranchId == null) {
                      _promptSelectBranch();
                    } else {
                      setState(() => _selectedIndex = 1);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    textStyle: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('Jelajahi Sekarang'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.camera_alt_rounded, size: 56, color: Color(0xFF60A5FA)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyBranchState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: AppTheme.accent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.storefront_rounded, size: 44, color: Color(0xFF3B82F6)),
          ),
          const SizedBox(height: 20),
          Text(
            'Pilih Cabang Terlebih Dahulu',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Pilih cabang GetCam untuk melihat katalog\nproduk yang tersedia di lokasi tersebut.',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppTheme.greyDark,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _showBranchSelector,
              icon: const Icon(Icons.location_on_outlined, size: 20),
              label: Text('Pilih Cabang', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySection() {
    final categories = [
      {'label': 'Kamera', 'icon': Icons.photo_camera_rounded, 'color': AppTheme.accent},
      {'label': 'Lensa', 'icon': Icons.camera_rounded, 'color': const Color(0xFF8B5CF6)},
      {'label': 'Stabilizer', 'icon': Icons.videocam_rounded, 'color': const Color(0xFF10B981)},
      {'label': 'Lighting', 'icon': Icons.light_mode_rounded, 'color': const Color(0xFFF59E0B)},
      {'label': 'Audio', 'icon': Icons.mic_rounded, 'color': AppTheme.errorRed},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kategori',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: categories.map((cat) {
            final label = cat['label'] as String;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() {
                  _catalogSelectedCategory = label;
                  _selectedIndex = 1;
                }),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: (cat['color'] as Color).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(cat['icon'] as IconData, color: cat['color'] as Color, size: 26),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF475569),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildRecommendationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Rekomendasi untukmu',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.primary,
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _selectedIndex = 1),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Lihat Semua',
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.accent),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_isLoadingProducts)
          ...List.generate(2, (_) => _buildProductSkeletonCard())
        else if (_productsError != null)
          _buildRecommendationError()
        else if (_products.isEmpty)
          _buildRecommendationEmpty()
        else
          ..._products.take(3).map((p) => _buildProductCard(p)),
      ],
    );
  }

  Widget _buildProductSkeletonCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 12,
                  width: 110,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationError() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.cloud_off_rounded, size: 20, color: Color(0xFFEF4444)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Gagal memuat rekomendasi',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _productsError ?? 'Terjadi kesalahan, coba lagi',
            style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.greyDark),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _loadProducts,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text('Coba Lagi', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.accent,
              side: const BorderSide(color: Color(0xFF3B82F6)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationEmpty() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          const Icon(Icons.inventory_2_outlined, size: 40, color: Color(0xFF94A3B8)),
          const SizedBox(height: 12),
          Text(
            'Belum ada produk di cabang ini',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppTheme.greyDark,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Product product) {
    IconData categoryIcon;
    Color categoryColor;

    switch (product.categoryName.toLowerCase()) {
      case 'kamera':
        categoryIcon = Icons.photo_camera_rounded;
        categoryColor = AppTheme.accent;
        break;
      case 'lensa':
        categoryIcon = Icons.camera_rounded;
        categoryColor = const Color(0xFF8B5CF6);
        break;
      case 'stabilizer':
        categoryIcon = Icons.videocam_rounded;
        categoryColor = const Color(0xFF10B981);
        break;
      case 'lighting':
        categoryIcon = Icons.light_mode_rounded;
        categoryColor = const Color(0xFFF59E0B);
        break;
      case 'audio':
        categoryIcon = Icons.mic_rounded;
        categoryColor = AppTheme.errorRed;
        break;
      case 'drone':
        categoryIcon = Icons.flight_rounded;
        categoryColor = const Color(0xFF06B6D4);
        break;
      case 'background & studio':
        categoryIcon = Icons.wallpaper_rounded;
        categoryColor = const Color(0xFFEC4899);
        break;
      case 'grip & rigging':
        categoryIcon = Icons.construction_rounded;
        categoryColor = const Color(0xFF64748B);
        break;
      case 'monitor & recorder':
        categoryIcon = Icons.monitor_rounded;
        categoryColor = const Color(0xFF6366F1);
        break;
      case 'penyimpanan':
        categoryIcon = Icons.sd_storage_rounded;
        categoryColor = const Color(0xFF14B8A6);
        break;
      default:
        categoryIcon = Icons.inventory_rounded;
        categoryColor = AppTheme.greyDark;
    }
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailScreen(
              product: product,
              branchId: _selectedBranchId,
              user: widget.user,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Product icon
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: categoryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(
                        product.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Icon(categoryIcon, color: categoryColor, size: 32),
                      ),
                    )
                  : Icon(categoryIcon, color: categoryColor, size: 32),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatHarga(product.pricePerDay),
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF2563EB),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: product.available
                          ? const Color(0xFFEFF6FF)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: product.available
                            ? const Color(0xFFBFDBFE)
                            : const Color(0xFFFECACA),
                      ),
                    ),
                    child: Text(
                      product.available ? 'Tersedia' : 'Stok Habis',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: product.available ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }

  String _formatHarga(double harga) {
    final value = harga.round();
    final digits = value.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return 'Rp $buffer/hari';
  }

  void _promptSelectBranch() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Pilih cabang terlebih dahulu', style: GoogleFonts.poppins()),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(label: 'Pilih', onPressed: _showBranchSelector),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ==================== CATALOG TAB ====================
  Widget _buildCatalogTab() {
    if (_selectedBranchId == null) {
      return _buildTabEmptyBranch('Katalog');
    }

    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: TextField(
            onChanged: (value) {
              setState(() => _catalogSearchQuery = value);
            },
            decoration: InputDecoration(
              hintText: 'Cari produk...',
              prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF94A3B8)),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 2),
              ),
            ),
          ),
        ),
        // Category chips (derived from real product data)
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _catalogCategories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = _catalogCategories[index];
              final isSelected = _catalogSelectedCategory == cat;
              return ChoiceChip(
                label: Text(cat, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500)),
                selected: isSelected,
                onSelected: (_) => setState(() => _catalogSelectedCategory = cat),
                selectedColor: AppTheme.accent.withValues(alpha: 0.15),
                backgroundColor: Colors.white,
                side: BorderSide(color: isSelected ? AppTheme.accent : const Color(0xFFE2E8F0)),
                labelStyle: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isSelected ? AppTheme.accent : AppTheme.greyDark,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        // Product list with filtering
        Expanded(
          child: _buildFilteredProductList(),
        ),
      ],
    );
  }

  List<String> get _catalogCategories {
    final categories = _products
        .map((p) => p.categoryName)
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return ['Semua', ...categories];
  }

  List<Product> _getFilteredProducts() {
    final searchQuery = _catalogSearchQuery.isEmpty ? '' : _catalogSearchQuery.toLowerCase();
    final selectedCategory = _catalogSelectedCategory;

    return _products.where((product) {
      final matchesSearch = searchQuery.isEmpty ||
          product.name.toLowerCase().contains(searchQuery) ||
          (product.description ?? '').toLowerCase().contains(searchQuery);

      final matchesCategory = selectedCategory == 'Semua' ||
          product.categoryName.toLowerCase() == selectedCategory.toLowerCase();

      return matchesSearch && matchesCategory;
    }).toList();
  }

  Widget _buildFilteredProductList() {
    if (_isLoadingProducts) {
      return _buildProductSkeleton();
    }

    if (_productsError != null) {
      return _buildProductError();
    }

    final filtered = _getFilteredProducts();
    if (filtered.isEmpty) {
      final isFiltered = _catalogSearchQuery.isNotEmpty || _catalogSelectedCategory != 'Semua';
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isFiltered ? Icons.search_off_rounded : Icons.inventory_outlined,
                size: 48,
                color: AppTheme.grey,
              ),
              const SizedBox(height: 12),
              Text(
                isFiltered
                    ? 'Tidak ada produk ditemukan'
                    : 'Belum ada produk di cabang ini',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.greyDark,
                ),
                textAlign: TextAlign.center,
              ),
              if (isFiltered) ...[
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => setState(() {
                    _catalogSearchQuery = '';
                    _catalogSelectedCategory = 'Semua';
                  }),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.accent,
                    side: const BorderSide(color: Color(0xFF3B82F6)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text('Reset Filter', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return _buildProductList(filtered);
  }

  Widget _buildProductError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppTheme.errorRed.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_off_rounded, size: 40, color: Color(0xFFEF4444)),
            ),
            const SizedBox(height: 20),
            Text(
              'Gagal memuat produk',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _productsError ?? 'Terjadi kesalahan, coba lagi',
              style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.greyDark),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadProducts,
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: Text('Coba Lagi', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: 4,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 14,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      height: 12,
                      width: 110,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProductList(List<Product> products) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: products.length,
      itemBuilder: (context, index) => _buildProductCard(products[index]),
    );
  }

  // ==================== RENTALS TAB ====================
  Widget _buildRentalsTab() {
    final rentals = <Map<String, dynamic>>[];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Riwayat Penyewaan',
            style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w600, color: AppTheme.primary),
          ),
          const SizedBox(height: 16),
          if (rentals.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(color: AppTheme.accent.withValues(alpha: 0.1), shape: BoxShape.circle),
                      child: const Icon(Icons.shopping_bag_outlined, size: 44, color: Color(0xFF3B82F6)),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Belum Ada Penyewaan',
                      style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.primary),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Mulai sewa kamera favorit Anda\ndari katalog produk.',
                      style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.greyDark),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => setState(() => _selectedIndex = 1),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                      child: Text('Lihat Katalog', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==================== PROFILE TAB ====================
  Widget _buildProfileTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: AppTheme.accent.withValues(alpha: 0.1),
                  child: Text(
                    widget.user.username.isNotEmpty ? widget.user.username[0].toUpperCase() : 'U',
                    style: GoogleFonts.poppins(fontSize: 32, fontWeight: FontWeight.w600, color: AppTheme.accent),
                  ),
                ),
                const SizedBox(height: 16),
                Text(widget.user.username, style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600, color: AppTheme.primary)),
                const SizedBox(height: 4),
                Text(widget.user.email, style: GoogleFonts.poppins(fontSize: 14, color: AppTheme.greyDark)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildProfileInfoCard('Role', widget.user.role),
          const SizedBox(height: 12),
          _buildProfileInfoCard('Cabang aktif', _selectedBranchName ?? 'Belum dipilih'),
          const SizedBox(height: 24),
          Text('Akun', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.primary)),
          const SizedBox(height: 12),
          ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFE2E8F0))),
            leading: const Icon(Icons.edit_rounded, color: Color(0xFF3B82F6)),
            title: Text('Edit Profil', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500)),
            trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Fitur edit profil belum tersedia', style: GoogleFonts.poppins())),
              );
            },
          ),
          const SizedBox(height: 8),
          ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFE2E8F0))),
            leading: const Icon(Icons.help_outline_rounded, color: Color(0xFF3B82F6)),
            title: Text('Bantuan', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500)),
            trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Hubungi admin untuk bantuan', style: GoogleFonts.poppins())),
              );
            },
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _showLogoutDialog,
              icon: const Icon(Icons.logout_rounded, color: Color(0xFFEF4444)),
              label: Text('Keluar', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: AppTheme.errorRed)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFEF4444)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileInfoCard(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.greyDark)),
          Flexible(
            child: Text(
              value,
              style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.primary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabEmptyBranch(String tabName) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(color: AppTheme.accent.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(Icons.storefront_rounded, size: 44, color: Color(0xFF3B82F6)),
            ),
            const SizedBox(height: 20),
            Text(
              'Pilih Cabang Terlebih Dahulu',
              style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.primary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Pilih cabang untuk melihat $tabName.',
              style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.greyDark),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _showBranchSelector,
              icon: const Icon(Icons.location_on_outlined, size: 20),
              label: Text('Pilih Cabang', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Keluar dari Akun?', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        content: Text('Anda yakin ingin keluar dari akun ini?', style: GoogleFonts.poppins(color: AppTheme.greyDark)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Batal', style: GoogleFonts.poppins())),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _performLogout();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Keluar', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );
  }

  Future<void> _performLogout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // ==================== BOTTOM NAV ====================
  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, Icons.home_rounded, Icons.home_outlined, 'Home'),
              _buildNavItem(1, Icons.grid_view_rounded, Icons.grid_view_outlined, 'Katalog'),
              _buildNavItem(2, Icons.receipt_long_rounded, Icons.receipt_long_outlined, 'Rental'),
              _buildNavItem(3, Icons.person_rounded, Icons.person_outline_rounded, 'Profile'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData activeIcon, IconData inactiveIcon, String label) {
    final isSelected = _selectedIndex == index;
    final color = isSelected ? AppTheme.accent : AppTheme.grey;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedIndex = index),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(isSelected ? activeIcon : inactiveIcon, color: color, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== BRANCH SELECTOR SHEET ====================
class _BranchSelectorSheet extends StatelessWidget {
  final List<dynamic> branches;
  final String? selectedBranchId;
  final Future<void> Function(dynamic branch) onSelected;

  const _BranchSelectorSheet({
    required this.branches,
    required this.selectedBranchId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pilih Cabang',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primary,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Pilih cabang untuk melihat ketersediaan barang',
            style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.greyDark),
          ),
          const SizedBox(height: 20),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: branches.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final branch = branches[index] as Map<String, dynamic>;
                final isSelected = selectedBranchId == branch['id_branch'].toString();
                return _BranchTile(
                  branch: branch,
                  isSelected: isSelected,
                  onTap: () => onSelected(branch),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BranchTile extends StatelessWidget {
  final Map<String, dynamic> branch;
  final bool isSelected;
  final VoidCallback onTap;

  const _BranchTile({required this.branch, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = branch['nama_cabang'] as String? ?? 'Cabang';
    final address = branch['alamat'] as String? ?? 'Alamat tidak tersedia';
    final jamBuka = branch['jam_buka'] as String?;
    final jamTutup = branch['jam_tutup'] as String?;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.accent.withValues(alpha: 0.06) : AppTheme.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppTheme.accent : const Color(0xFFE2E8F0),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.accent : const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.store_rounded,
                  color: isSelected ? Colors.white : AppTheme.greyDark,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      address,
                      style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.greyDark),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (jamBuka != null && jamTutup != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.access_time_rounded, size: 12, color: Color(0xFF94A3B8)),
                          const SizedBox(width: 4),
                          Text(
                            '$jamBuka - $jamTutup',
                            style: GoogleFonts.poppins(fontSize: 11, color: AppTheme.grey),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (isSelected)
                const Icon(Icons.check_circle_rounded, color: Color(0xFF3B82F6), size: 24)
              else
                OutlinedButton(
                  onPressed: onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.accent,
                    side: const BorderSide(color: Color(0xFF3B82F6)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    textStyle: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('Pilih'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
