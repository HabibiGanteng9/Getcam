import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/product_model.dart';
import '../../../models/user_model.dart';
import '../../../services/product_service.dart';
import '../../../widgets/common/app_state_views.dart';
import '../../../widgets/customer/app_top_bar.dart';
import '../../../widgets/customer/product_card.dart';
import '../../product_detail/product_detail_screen.dart';

/// Tab katalog: pencarian, filter kategori dari data nyata, dan kisi produk
/// yang tersedia di cabang terpilih.
class CatalogTab extends StatefulWidget {
  final User user;
  final String? branchId;
  final String? branchName;
  final Future<void> Function() onPickBranch;

  /// Kategori yang diminta dari tab lain (mis. ketukan chip di beranda).
  final String? initialCategory;

  const CatalogTab({
    super.key,
    required this.user,
    required this.branchId,
    required this.branchName,
    required this.onPickBranch,
    this.initialCategory,
  });

  @override
  State<CatalogTab> createState() => CatalogTabState();
}

class CatalogTabState extends State<CatalogTab> {
  final _productService = ProductService();
  final _searchController = TextEditingController();

  List<Product> _products = [];
  bool _isLoading = false;
  String? _error;

  String _query = '';
  String _category = 'Semua';

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory ?? 'Semua';
    _load();
  }

  @override
  void didUpdateWidget(covariant CatalogTab oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.branchId != widget.branchId) {
      _load();
    }

    if (oldWidget.initialCategory != widget.initialCategory &&
        widget.initialCategory != null) {
      setState(() => _category = widget.initialCategory!);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Dipanggil dari luar untuk memilih kategori tertentu.
  void selectCategory(String category) {
    setState(() => _category = category);
  }

  /// Mengembalikan pencarian dan filter ke keadaan awal, dipakai saat
  /// cabang berganti karena kategori tiap cabang berbeda.
  void resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _category = 'Semua';
    });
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
        if (_category != 'Semua' &&
            !products.any((p) => p.categoryName == _category)) {
          _category = 'Semua';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  List<String> get _categories {
    final names = _products
        .map((p) => p.categoryName)
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return ['Semua', ...names];
  }

  List<Product> get _filtered {
    final query = _query.trim().toLowerCase();

    return _products.where((product) {
      final matchesQuery = query.isEmpty ||
          product.name.toLowerCase().contains(query) ||
          (product.description ?? '').toLowerCase().contains(query);
      final matchesCategory =
          _category == 'Semua' || product.categoryName == _category;

      return matchesQuery && matchesCategory;
    }).toList();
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

  void _resetFilter() {
    _searchController.clear();
    setState(() {
      _query = '';
      _category = 'Semua';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomerPageHeader(
                title: 'Katalog',
                subtitle: widget.branchName == null
                    ? 'Pilih cabang untuk melihat stok'
                    : 'Stok di ${widget.branchName}',
              ),
              const SizedBox(height: 14),
              _buildSearchField(),
            ],
          ),
        ),
        if (widget.branchId != null) ...[
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final name = _categories[index];
                return _CategoryChip(
                  label: name,
                  selected: _category == name,
                  onTap: () => setState(() => _category = name),
                );
              },
            ),
          ),
          const SizedBox(height: 4),
        ],
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildSearchField() {
    return SizedBox(
      height: AppTheme.inputHeight,
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _query = value),
        textInputAction: TextInputAction.search,
        style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.ink),
        decoration: InputDecoration(
          hintText: 'Cari produk',
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Hapus pencarian',
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (widget.branchId == null) {
      return AppEmptyState(
        icon: Icons.storefront_rounded,
        title: 'Pilih cabang dulu',
        message: 'Stok dan harga mengikuti cabang tempat Anda mengambil '
            'barang.',
        actionLabel: 'Pilih Cabang',
        onAction: widget.onPickBranch,
      );
    }

    if (_isLoading) {
      return _buildSkeletonGrid();
    }

    if (_error != null) {
      return AppErrorState(message: _error!, onRetry: _load);
    }

    final products = _filtered;

    if (products.isEmpty) {
      final filtered = _query.trim().isNotEmpty || _category != 'Semua';

      return AppEmptyState(
        icon: filtered
            ? Icons.search_off_rounded
            : Icons.inventory_2_outlined,
        title: filtered ? 'Tidak ada yang cocok' : 'Belum ada produk',
        message: filtered
            ? 'Coba kata kunci lain atau lihat semua kategori.'
            : 'Cabang ini belum memiliki produk terdaftar.',
        actionLabel: filtered ? 'Reset Filter' : null,
        onAction: filtered ? _resetFilter : null,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.accentStrong,
      child: GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.68,
        ),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final product = products[index];
          return ProductGridCard(
            product: product,
            onTap: () => _openProduct(product),
          );
        },
      ),
    );
  }

  Widget _buildSkeletonGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.68,
      ),
      itemCount: 6,
      itemBuilder: (_, _) => const AppProductSkeleton(),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppTheme.accentStrong : AppTheme.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppTheme.accentStrong : AppTheme.line,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: selected ? AppTheme.white : AppTheme.inkSoft,
            ),
          ),
        ),
      ),
    );
  }
}
