import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/admin_product_model.dart';
import '../../../models/branch_model.dart';
import '../../../models/category_model.dart';
import '../../../services/admin_service.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/admin/admin_confirm_dialog.dart';
import '../../../widgets/admin/admin_page_header.dart';
import '../../../widgets/admin/admin_search_field.dart';
import '../../../widgets/admin/admin_state_view.dart';
import '../../../widgets/admin/status_badge.dart';
import 'admin_product_form_screen.dart';

/// Daftar seluruh produk lintas cabang dari `GET /api/products/admin/all`.
///
/// Endpoint ini sudah menyertakan produk nonaktif, produk berstok 0, dan
/// produk yang belum punya baris `product_stocks` sama sekali.
class AdminProductListScreen extends StatefulWidget {
  const AdminProductListScreen({super.key});

  @override
  State<AdminProductListScreen> createState() => _AdminProductListScreenState();
}

class _AdminProductListScreenState extends State<AdminProductListScreen> {
  final AdminService _service = AdminService();

  List<AdminProduct> _products = [];
  List<CategoryModel> _categories = [];
  List<BranchModel> _branches = [];

  bool _isLoading = true;
  String? _error;

  String _search = '';
  String _statusFilter = 'semua';
  int? _categoryFilter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _service.getAllProducts(),
        _service.getCategories(),
        _service.getBranches(),
      ]);

      if (!mounted) return;

      setState(() {
        _products = results[0] as List<AdminProduct>;
        _categories = results[1] as List<CategoryModel>;
        _branches = results[2] as List<BranchModel>;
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

  List<AdminProduct> get _filtered {
    final keyword = _search.trim().toLowerCase();

    return _products.where((product) {
      if (_statusFilter == 'aktif' && !product.aktif) return false;
      if (_statusFilter == 'nonaktif' && product.aktif) return false;
      if (_categoryFilter != null && product.categoryId != _categoryFilter) {
        return false;
      }
      if (keyword.isEmpty) return true;

      return product.nama.toLowerCase().contains(keyword) ||
          product.categoryName.toLowerCase().contains(keyword);
    }).toList();
  }

  Future<void> _openForm({AdminProduct? product}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminProductFormScreen(
          product: product,
          categories: _categories,
          branches: _branches,
        ),
      ),
    );

    if (saved == true) {
      await _load();
    }
  }

  Future<void> _delete(AdminProduct product) async {
    final confirmed = await AdminConfirmDialog.show(
      context,
      title: 'Hapus Produk?',
      message:
          '"${product.nama}" akan dinonaktifkan dan tidak muncul lagi di '
          'katalog customer.',
      confirmLabel: 'Hapus',
      destructive: true,
      note: 'Produk tidak dihapus permanen, hanya diubah statusnya menjadi '
          'nonaktif.',
    );

    if (!confirmed || !mounted) return;

    try {
      await _service.deleteProduct(product.id);
      if (!mounted) return;

      _showMessage('Produk "${product.nama}" berhasil dihapus');
      await _load();
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(fontSize: 12)),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading ? null : () => _openForm(),
        backgroundColor: AppTheme.accentStrong,
        foregroundColor: AppTheme.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          'Tambah',
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: AdminStateView(
        isLoading: _isLoading,
        error: _error,
        onRetry: _load,
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    final filtered = _filtered;

    return RefreshIndicator(
      color: AppTheme.accentStrong,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          AdminPageHeader(
            title: 'Manajemen Produk',
            subtitle: '${_products.length} produk · ${_branches.length} cabang aktif',
          ),
          const SizedBox(height: 16),
          AdminSearchField(
            hint: 'Cari nama atau kategori produk',
            value: _search,
            onChanged: (value) => setState(() => _search = value),
          ),
          const SizedBox(height: 10),
          AdminFilterChips(
            options: const ['semua', 'aktif', 'nonaktif'],
            selected: _statusFilter,
            onSelected: (value) => setState(() => _statusFilter = value),
            labelBuilder: (value) => value == 'semua'
                ? 'Semua'
                : value == 'aktif'
                    ? 'Aktif'
                    : 'Nonaktif',
          ),
          const SizedBox(height: 10),
          _buildCategoryFilter(),
          const SizedBox(height: 16),
          if (_products.isEmpty)
            _buildEmptyProductState()
          else if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Text(
                'Tidak ada produk yang cocok dengan filter.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppTheme.greyDark,
                ),
              ),
            )
          else
            ...filtered.map(_buildProductCard),
        ],
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final category = isAll ? null : _categories[index - 1];
          final isSelected = isAll
              ? _categoryFilter == null
              : _categoryFilter == category!.id;

          return GestureDetector(
            onTap: () => setState(
              () => _categoryFilter = isAll ? null : category!.id,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primary
                    : AppTheme.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.primary
                      : AppTheme.line,
                ),
              ),
              child: Text(
                isAll ? 'Semua Kategori' : category!.nama,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? AppTheme.surface : AppTheme.greyDark,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyProductState() {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          border: Border.all(color: AppTheme.line),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 40,
              color: AppTheme.accentStrong,
            ),
            const SizedBox(height: 12),
            Text(
              'Belum ada produk',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tambahkan produk pertama untuk mulai menyewakan.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: AppTheme.greyDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductCard(AdminProduct product) {
    final imageUrl = product.fotoProduct;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppTheme.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        onTap: () => _openForm(product: product),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                    child: Container(
                      width: 58,
                      height: 58,
                      color: AppTheme.accentSoft,
                      child: imageUrl != null && imageUrl.isNotEmpty
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.camera_alt_outlined,
                                color: AppTheme.accentStrong,
                                size: 26,
                              ),
                            )
                          : const Icon(
                              Icons.camera_alt_outlined,
                              color: AppTheme.accentStrong,
                              size: 26,
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.nama,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          product.categoryName,
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: AppTheme.greyDark,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${Formatters.rupiah(product.hargaSewa)} / hari',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.accentStrong,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge.aktif(product.status),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildMeta(
                    Icons.warehouse_outlined,
                    '${product.totalStok} unit',
                  ),
                  const SizedBox(width: 14),
                  _buildMeta(
                    Icons.storefront_outlined,
                    '${product.jumlahCabang} cabang',
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _openForm(product: product),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(
                      'Edit',
                      style: GoogleFonts.poppins(fontSize: 11),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.accentStrong,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _delete(product),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppTheme.errorRed,
                    ),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Hapus produk',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMeta(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppTheme.grey),
        const SizedBox(width: 4),
        Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: 10,
            color: AppTheme.greyDark,
          ),
        ),
      ],
    );
  }
}
