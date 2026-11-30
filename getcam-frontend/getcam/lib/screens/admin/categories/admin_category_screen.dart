import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/admin_product_model.dart';
import '../../../models/category_model.dart';
import '../../../services/admin_service.dart';
import '../../../widgets/admin/admin_page_header.dart';
import '../../../widgets/admin/admin_state_view.dart';

/// Daftar kategori produk.
///
/// Backend hanya menyediakan `GET /api/categories`; endpoint tambah, ubah,
/// dan hapus kategori belum ada. Tombol aksi karena itu ditampilkan
/// nonaktif dengan penjelasan, bukan dibuat seolah berfungsi.
class AdminCategoryScreen extends StatefulWidget {
  const AdminCategoryScreen({super.key});

  @override
  State<AdminCategoryScreen> createState() => _AdminCategoryScreenState();
}

class _AdminCategoryScreenState extends State<AdminCategoryScreen> {
  final AdminService _service = AdminService();

  List<CategoryModel> _categories = [];
  Map<int, int> _productCount = {};
  bool _isLoading = true;
  String? _error;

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
        _service.getCategories(),
        _service.getAllProducts(),
      ]);

      final categories = results[0] as List<CategoryModel>;
      final products = results[1] as List<AdminProduct>;

      final counts = <int, int>{};
      for (final product in products) {
        counts[product.categoryId] = (counts[product.categoryId] ?? 0) + 1;
      }

      if (!mounted) return;

      setState(() {
        _categories = categories;
        _productCount = counts;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: RefreshIndicator(
        color: AppTheme.accent,
        onRefresh: _load,
        child: AdminStateView(
          isLoading: _isLoading,
          error: _error,
          isEmpty: _categories.isEmpty,
          emptyIcon: Icons.category_outlined,
          emptyTitle: 'Belum ada kategori',
          emptyMessage: 'Kategori akan tampil di sini.',
          onRetry: _load,
          child: _buildContent(),
        ),
      ),
    );
  }

  Widget _buildContent() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        AdminPageHeader(
          title: 'Manajemen Kategori',
          subtitle: '${_categories.length} kategori terdaftar',
        ),
        const SizedBox(height: 16),
        _buildUnavailableNotice(),
        const SizedBox(height: 16),
        ..._categories.map(_buildCategoryCard),
      ],
    );
  }

  Widget _buildUnavailableNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: Color(0xFFB45309),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Tambah, ubah, dan hapus kategori belum dapat dilakukan dari '
              'aplikasi karena backend belum menyediakan endpoint '
              'POST/PUT/DELETE /api/categories.',
              style: GoogleFonts.poppins(
                fontSize: 10,
                height: 1.5,
                color: const Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(CategoryModel category) {
    final jumlah = _productCount[category.id] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.category_outlined,
              size: 20,
              color: AppTheme.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.nama,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                if (category.deskripsi != null &&
                    category.deskripsi!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    category.deskripsi!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppTheme.greyDark,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$jumlah produk',
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppTheme.greyDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
