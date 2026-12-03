import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/product_model.dart';
import '../../../models/user_model.dart';
import '../../../services/product_service.dart';
import '../../../widgets/common/app_card.dart';
import '../../../widgets/common/app_state_views.dart';
import '../../../widgets/customer/brand_logo.dart';
import '../../../widgets/customer/product_card.dart';
import '../../cart/cart_screen.dart';
import '../../product_detail/product_detail_screen.dart';

/// Tab beranda: sambutan, pintasan kategori, dan rekomendasi produk dari
/// cabang yang sedang dipilih.
class HomeTab extends StatefulWidget {
  final User user;
  final String? branchId;
  final String? branchName;
  final Future<void> Function() onPickBranch;
  final VoidCallback onOpenCatalog;
  final ValueChanged<String>? onOpenCategory;

  const HomeTab({
    super.key,
    required this.user,
    required this.branchId,
    required this.branchName,
    required this.onPickBranch,
    required this.onOpenCatalog,
    this.onOpenCategory,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final _productService = ProductService();

  List<Product> _products = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant HomeTab oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.branchId != widget.branchId) {
      _load();
    }
  }

  Future<void> _load() async {
    final branchId = widget.branchId;

    if (branchId == null) {
      if (!mounted) return;
      setState(() {
        _products = [];
        _isLoading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final products = await _productService.getProducts(branchId: branchId);
      if (!mounted) return;
      setState(() {
        _products = products;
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

  Future<void> _refresh() async {
    await _load();
  }

  void _openProduct(Product product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(
          product: product,
          branchId: widget.branchId,
          user: widget.user,
        ),
      ),
    );
  }

  void _openCart() {
    final branchId = widget.branchId;

    if (branchId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih cabang terlebih dahulu')),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CartScreen(branchId: branchId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      color: AppTheme.accentStrong,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          _buildTopBar(),
          const SizedBox(height: 20),
          _buildBranchCard(),
          const SizedBox(height: 20),
          _buildSearchBar(),
          const SizedBox(height: 16),
          _buildPromoCard(),
          const SizedBox(height: 24),
          if (widget.branchId == null)
            _buildEmptyBranch()
          else ...[
            _buildSectionHeader('Kategori'),
            const SizedBox(height: 12),
            _buildCategories(),
            const SizedBox(height: 24),
            _buildSectionHeader(
              'Rekomendasi',
              actionLabel: 'Lihat semua',
              onAction: widget.onOpenCatalog,
            ),
            const SizedBox(height: 12),
            ..._buildRecommendations(),
          ],
        ],
      ),
    );
  }

  // ==================== BAGIAN ATAS ====================

  Widget _buildTopBar() {
    final initial = widget.user.username.isNotEmpty
        ? widget.user.username[0].toUpperCase()
        : 'U';

    return Row(
      children: [
        const BrandLogo(fontSize: 22, markOnly: true),
        const Spacer(),
        IconButton(
          tooltip: 'Keranjang',
          onPressed: _openCart,
          icon: const Icon(
            Icons.shopping_bag_outlined,
            size: 22,
            color: AppTheme.ink,
          ),
        ),
        const SizedBox(width: 4),
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppTheme.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Text(
            initial,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.accentStrong,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBranchCard() {
    final selected = widget.branchName != null;

    return AppCard(
      onTap: widget.onPickBranch,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.accentSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              size: 18,
              color: AppTheme.accentStrong,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selected ? 'Diambil di' : 'Belum ada cabang',
                  style: AppTheme.labelSmall,
                ),
                const SizedBox(height: 1),
                Text(
                  widget.branchName ?? 'Pilih cabang terdekat',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.titleCard,
                ),
              ],
            ),
          ),
          Text(
            selected ? 'Ganti' : 'Pilih',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.accentStrong,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.branchId == null
            ? widget.onPickBranch
            : widget.onOpenCatalog,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        child: Container(
          height: AppTheme.inputHeight,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
            border: Border.all(color: AppTheme.line),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.search_rounded,
                size: 20,
                color: AppTheme.muted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Cari kamera, lensa, atau lighting',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: AppTheme.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPromoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sewa per hari,\nbayar sesuai pemakaian',
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                    color: AppTheme.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Stok dihitung per cabang, jadi yang tampil '
                  'benar-benar tersedia.',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    height: 1.5,
                    color: AppTheme.onPrimaryMuted,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 38,
                  child: ElevatedButton(
                    onPressed: widget.branchId == null
                        ? widget.onPickBranch
                        : widget.onOpenCatalog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentStrong,
                      foregroundColor: AppTheme.white,
                      elevation: 0,
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusControl),
                      ),
                      textStyle: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: Text(
                      widget.branchId == null ? 'Pilih Cabang' : 'Jelajahi',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppTheme.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            ),
            child: const Icon(
              Icons.camera_alt_rounded,
              size: 34,
              color: AppTheme.onPrimaryAccent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    String title, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return AppSectionHeader(
      title: title,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  // ==================== KATEGORI ====================

  Widget _buildCategories() {
    final categories = <String>{
      for (final product in _products)
        if (product.categoryName.isNotEmpty) product.categoryName,
    }.toList()
      ..sort();

    if (categories.isEmpty) {
      return Text(
        'Kategori muncul setelah produk tersedia di cabang ini.',
        style: AppTheme.caption,
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final name in categories.take(6))
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                final handler = widget.onOpenCategory;
                if (handler == null) {
                  widget.onOpenCatalog();
                } else {
                  handler(name);
                }
              },
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppTheme.line),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CategoryVisual.icon(name),
                      size: 15,
                      color: CategoryVisual.color(name),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      name,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ==================== REKOMENDASI ====================

  List<Widget> _buildRecommendations() {
    if (_isLoading) {
      return const [
        AppProductSkeleton(),
        SizedBox(height: 12),
        AppProductSkeleton(),
      ];
    }

    if (_error != null) {
      return [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 18,
                    color: AppTheme.errorRed,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Gagal memuat rekomendasi',
                      style: AppTheme.titleCard,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(_error!, style: AppTheme.body),
              const SizedBox(height: 12),
              SizedBox(
                height: 36,
                child: OutlinedButton(
                  onPressed: _load,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text('Coba lagi'),
                ),
              ),
            ],
          ),
        ),
      ];
    }

    if (_products.isEmpty) {
      return [
        AppCard(
          child: Column(
            children: [
              const Icon(
                Icons.inventory_2_outlined,
                size: 28,
                color: AppTheme.muted,
              ),
              const SizedBox(height: 8),
              Text(
                'Belum ada produk di cabang ini',
                textAlign: TextAlign.center,
                style: AppTheme.body,
              ),
            ],
          ),
        ),
      ];
    }

    return [
      for (final product in _products.take(3)) ...[
        ProductRow(
          product: product,
          onTap: () => _openProduct(product),
        ),
        const SizedBox(height: 10),
      ],
    ];
  }

  // ==================== KEADAAN KOSONG ====================

  Widget _buildEmptyBranch() {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppTheme.canvas,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.storefront_rounded,
              size: 28,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Pilih cabang dulu',
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Katalog dan stok berbeda di setiap cabang, jadi kami perlu tahu '
            'di mana Anda akan mengambil barang.',
            textAlign: TextAlign.center,
            style: AppTheme.body,
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              onPressed: widget.onPickBranch,
              icon: const Icon(Icons.location_on_outlined, size: 18),
              label: const Text('Pilih Cabang'),
            ),
          ),
        ],
      ),
    );
  }
}

