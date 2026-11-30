import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/branch_model.dart';
import '../../../models/branch_stock_model.dart';
import '../../../models/category_model.dart';
import '../../../services/admin_service.dart';
import '../../../widgets/admin/admin_confirm_dialog.dart';
import '../../../widgets/admin/admin_page_header.dart';
import '../../../widgets/admin/admin_state_view.dart';
import 'admin_branch_form_screen.dart';
import 'admin_branch_stock_screen.dart';

/// Daftar cabang beserta akses ke pengelolaan stok per cabang.
class AdminBranchScreen extends StatefulWidget {
  const AdminBranchScreen({super.key});

  @override
  State<AdminBranchScreen> createState() => _AdminBranchScreenState();
}

class _AdminBranchScreenState extends State<AdminBranchScreen> {
  final AdminService _service = AdminService();

  List<BranchModel> _branches = [];
  List<CategoryModel> _categories = [];
  Map<int, int> _productCount = {};
  Map<int, int> _totalStock = {};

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
        _service.getBranches(),
        _service.getCategories(),
        _service.getStocks(),
      ]);

      final branches = results[0] as List<BranchModel>;
      final categories = results[1] as List<CategoryModel>;
      final stocks = results[2] as List<BranchStock>;

      final counts = <int, int>{};
      final totals = <int, int>{};

      for (final stock in stocks) {
        final branchId = stock.branchId;

        counts[branchId] = (counts[branchId] ?? 0) + 1;
        totals[branchId] = (totals[branchId] ?? 0) + stock.stok;
      }

      if (!mounted) return;

      setState(() {
        _branches = branches;
        _categories = categories;
        _productCount = counts;
        _totalStock = totals;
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

  Future<void> _openForm({BranchModel? branch}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminBranchFormScreen(branch: branch),
      ),
    );

    if (saved == true) await _load();
  }

  Future<void> _deactivate(BranchModel branch) async {
    final confirmed = await AdminConfirmDialog.show(
      context,
      title: 'Nonaktifkan Cabang?',
      message:
          'Cabang "${branch.nama}" akan dinonaktifkan dan tidak muncul lagi '
          'di aplikasi customer.',
      confirmLabel: 'Nonaktifkan',
      destructive: true,
      note: 'Backend tidak menyediakan cara mengaktifkan kembali cabang dari '
          'aplikasi. Cabang juga akan hilang dari daftar ini setelah '
          'dinonaktifkan.',
    );

    if (!confirmed || !mounted) return;

    try {
      await _service.deactivateBranch(branch.id);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cabang "${branch.nama}" berhasil dinonaktifkan',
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
        onPressed: _isLoading ? null : () => _openForm(),
        backgroundColor: AppTheme.accent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          'Cabang',
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: AdminStateView(
        isLoading: _isLoading,
        error: _error,
        isEmpty: _branches.isEmpty,
        emptyIcon: Icons.storefront_outlined,
        emptyTitle: 'Belum ada cabang',
        emptyMessage: 'Tambahkan cabang untuk mulai menyewakan produk.',
        onRetry: _load,
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    return RefreshIndicator(
      color: AppTheme.accent,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          AdminPageHeader(
            title: 'Cabang & Stok',
            subtitle: '${_branches.length} cabang aktif',
          ),
          const SizedBox(height: 16),
          ..._branches.map(_buildBranchCard),
          const SizedBox(height: 12),
          _buildNote(),
        ],
      ),
    );
  }

  Widget _buildBranchCard(BranchModel branch) {
    final produk = _productCount[branch.id] ?? 0;
    final stok = _totalStock[branch.id] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.storefront_outlined,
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
                        branch.nama,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        branch.alamat,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: AppTheme.greyDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Telp: ${branch.noHp}',
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: AppTheme.greyDark,
              ),
            ),
            const Divider(height: 22),
            Row(
              children: [
                _buildChip('$produk produk'),
                const SizedBox(width: 8),
                _buildChip('$stok unit'),
                const Spacer(),
                IconButton(
                  tooltip: 'Kelola stok',
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdminBranchStockScreen(
                          branch: branch,
                          categories: _categories,
                        ),
                      ),
                    );

                    if (mounted) await _load();
                  },
                  icon: const Icon(
                    Icons.warehouse_outlined,
                    size: 18,
                    color: AppTheme.accent,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: 'Edit cabang',
                  onPressed: () => _openForm(branch: branch),
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: AppTheme.greyDark,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: 'Nonaktifkan cabang',
                  onPressed: () => _deactivate(branch),
                  icon: const Icon(
                    Icons.power_settings_new_rounded,
                    size: 18,
                    color: AppTheme.errorRed,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: AppTheme.greyDark,
        ),
      ),
    );
  }

  Widget _buildNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppTheme.accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Daftar ini hanya menampilkan cabang berstatus aktif. '
              'Cabang yang dinonaktifkan tidak dapat ditampilkan atau '
              'diaktifkan kembali karena keterbatasan endpoint backend.',
              style: GoogleFonts.poppins(
                fontSize: 10,
                height: 1.5,
                color: const Color(0xFF1E40AF),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
