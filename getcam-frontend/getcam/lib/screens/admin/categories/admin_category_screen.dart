import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/admin_product_model.dart';
import '../../../models/category_model.dart';
import '../../../services/admin_service.dart';
import '../../../widgets/admin/admin_confirm_dialog.dart';
import '../../../widgets/admin/admin_page_header.dart';
import '../../../widgets/admin/admin_state_view.dart';

/// Manajemen kategori: daftar, tambah, ubah, dan hapus.
///
/// Jumlah produk per kategori dihitung dari `GET /api/products/admin/all`
/// (seluruh produk lintas cabang, termasuk yang nonaktif).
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

  Future<void> _openForm({CategoryModel? category}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _CategoryFormDialog(category: category),
    );

    if (saved == true) {
      await _load();
    }
  }

  Future<void> _deleteCategory(CategoryModel category) async {
    final jumlah = _productCount[category.id] ?? 0;

    if (jumlah > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Kategori "${category.nama}" masih dipakai $jumlah produk. '
            'Pindahkan produk ke kategori lain terlebih dahulu.',
            style: GoogleFonts.poppins(fontSize: 12),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final confirmed = await AdminConfirmDialog.show(
      context,
      title: 'Hapus Kategori?',
      message:
          'Kategori "${category.nama}" akan dihapus permanen dan tidak dapat '
          'dikembalikan.',
      confirmLabel: 'Hapus',
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    try {
      await _service.deleteCategory(category.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Kategori "${category.nama}" dihapus.',
            style: GoogleFonts.poppins(fontSize: 12),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );

      await _load();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: GoogleFonts.poppins(fontSize: 12),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppTheme.accentStrong,
        foregroundColor: AppTheme.white,
        icon: const Icon(Icons.add_rounded, size: 20),
        label: Text(
          'Kategori',
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: AppTheme.accentStrong,
        onRefresh: _load,
        child: AdminStateView(
          isLoading: _isLoading,
          error: _error,
          isEmpty: _categories.isEmpty,
          emptyIcon: Icons.category_outlined,
          emptyTitle: 'Belum ada kategori',
          emptyMessage: 'Tambahkan kategori lewat tombol di kanan bawah.',
          onRetry: _load,
          child: _buildContent(),
        ),
      ),
    );
  }

  Widget _buildContent() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
      children: [
        AdminPageHeader(
          title: 'Manajemen Kategori',
          subtitle: '${_categories.length} kategori terdaftar',
        ),
        const SizedBox(height: 16),
        ..._categories.map(_buildCategoryCard),
      ],
    );
  }

  Widget _buildCategoryCard(CategoryModel category) {
    final jumlah = _productCount[category.id] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.accentStrong.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusControl),
            ),
            child: const Icon(
              Icons.category_outlined,
              size: 20,
              color: AppTheme.accentStrong,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
                const SizedBox(height: 6),
                Text(
                  '$jumlah produk',
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: jumlah > 0 ? AppTheme.accentStrong : AppTheme.grey,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Ubah kategori',
            icon: const Icon(Icons.edit_outlined, size: 18),
            color: AppTheme.greyDark,
            onPressed: () => _openForm(category: category),
          ),
          IconButton(
            tooltip: 'Hapus kategori',
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            color: AppTheme.errorRed,
            onPressed: () => _deleteCategory(category),
          ),
        ],
      ),
    );
  }
}

/// Dialog tambah/ubah kategori.
class _CategoryFormDialog extends StatefulWidget {
  final CategoryModel? category;

  const _CategoryFormDialog({this.category});

  @override
  State<_CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<_CategoryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final AdminService _service = AdminService();

  late final TextEditingController _namaController =
      TextEditingController(text: widget.category?.nama ?? '');
  late final TextEditingController _deskripsiController =
      TextEditingController(text: widget.category?.deskripsi ?? '');

  bool _isSaving = false;
  String? _error;

  bool get _isEdit => widget.category != null;

  @override
  void dispose() {
    _namaController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      if (_isEdit) {
        await _service.updateCategory(
          id: widget.category!.id,
          nama: _namaController.text.trim(),
          deskripsi: _deskripsiController.text.trim(),
        );
      } else {
        await _service.createCategory(
          nama: _namaController.text.trim(),
          deskripsi: _deskripsiController.text.trim(),
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusCard)),
      title: Text(
        _isEdit ? 'Ubah Kategori' : 'Tambah Kategori',
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppTheme.primary,
        ),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _namaController,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Nama kategori'),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Nama kategori wajib diisi';
                  if (text.length > 100) return 'Maksimal 100 karakter';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deskripsiController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (opsional)',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppTheme.errorRed,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: Text('Batal', style: GoogleFonts.poppins(fontSize: 12)),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accentStrong,
            foregroundColor: AppTheme.white,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.white,
                  ),
                )
              : Text(
                  'Simpan',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ],
    );
  }
}
