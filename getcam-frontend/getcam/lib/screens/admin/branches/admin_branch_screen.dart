import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/branch_model.dart';
import '../../../models/branch_stock_model.dart';
import '../../../services/admin_service.dart';
import '../../../widgets/admin/admin_confirm_dialog.dart';
import '../../../widgets/admin/admin_page_header.dart';
import '../../../widgets/admin/admin_search_field.dart';
import '../../../widgets/admin/admin_state_view.dart';
import '../../../widgets/admin/status_badge.dart';
import 'admin_branch_form_screen.dart';
import 'admin_branch_stock_screen.dart';

/// Daftar cabang beserta akses ke pengelolaan stok per cabang.
///
/// Memakai `GET /api/branches/admin/all` sehingga cabang nonaktif tetap
/// terlihat dan bisa diaktifkan kembali.
class AdminBranchScreen extends StatefulWidget {
  const AdminBranchScreen({super.key});

  @override
  State<AdminBranchScreen> createState() => _AdminBranchScreenState();
}

class _AdminBranchScreenState extends State<AdminBranchScreen> {
  final AdminService _service = AdminService();

  List<BranchModel> _branches = [];
  Map<int, int> _productCount = {};
  Map<int, int> _totalStock = {};

  bool _isLoading = true;
  String? _error;

  String _statusFilter = 'active';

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
        _service.getAllBranches(),
        _service.getStocks(),
      ]);

      final branches = results[0] as List<BranchModel>;
      final stocks = results[1] as List<BranchStock>;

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

  List<BranchModel> get _filtered {
    switch (_statusFilter) {
      case 'active':
        return _branches.where((branch) => branch.aktif).toList();
      case 'inactive':
        return _branches.where((branch) => !branch.aktif).toList();
      default:
        return _branches;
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

  Future<void> _setStatus(BranchModel branch, {required bool aktif}) async {
    final confirmed = await AdminConfirmDialog.show(
      context,
      title: aktif ? 'Aktifkan Cabang?' : 'Nonaktifkan Cabang?',
      message: aktif
          ? 'Cabang "${branch.nama}" akan aktif kembali dan muncul di '
              'aplikasi customer.'
          : 'Cabang "${branch.nama}" akan dinonaktifkan dan tidak muncul lagi '
              'di aplikasi customer.',
      confirmLabel: aktif ? 'Aktifkan' : 'Nonaktifkan',
      destructive: !aktif,
      note: aktif
          ? null
          : 'Data stok dan riwayat penyewaan cabang tetap tersimpan. Cabang '
              'tetap terlihat di panel admin dan dapat diaktifkan kembali.',
    );

    if (!confirmed || !mounted) return;

    try {
      await _service.updateBranch(
        id: branch.id,
        nama: branch.nama,
        alamat: branch.alamat,
        noHp: branch.noHp,
        status: aktif ? 'active' : 'inactive',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cabang "${branch.nama}" berhasil '
            '${aktif ? 'diaktifkan' : 'dinonaktifkan'}',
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
        backgroundColor: AppTheme.accentStrong,
        foregroundColor: AppTheme.white,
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
    final filtered = _filtered;
    final jumlahAktif = _branches.where((branch) => branch.aktif).length;

    return RefreshIndicator(
      color: AppTheme.accentStrong,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          AdminPageHeader(
            title: 'Cabang & Stok',
            subtitle:
                '$jumlahAktif aktif · ${_branches.length - jumlahAktif} nonaktif',
          ),
          const SizedBox(height: 14),
          AdminFilterChips(
            options: const ['active', 'inactive', 'semua'],
            selected: _statusFilter,
            onSelected: (value) => setState(() => _statusFilter = value),
            labelBuilder: (value) => switch (value) {
              'active' => 'Aktif',
              'inactive' => 'Nonaktif',
              _ => 'Semua',
            },
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Text(
                _statusFilter == 'inactive'
                    ? 'Tidak ada cabang nonaktif.'
                    : 'Belum ada cabang pada filter ini.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppTheme.greyDark,
                ),
              ),
            )
          else
            ...filtered.map(_buildBranchCard),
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
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppTheme.line),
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
                    color: (branch.aktif ? AppTheme.accentStrong : AppTheme.grey)
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                  ),
                  child: Icon(
                    Icons.storefront_outlined,
                    size: 20,
                    color: branch.aktif ? AppTheme.accentStrong : AppTheme.grey,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        branch.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                const SizedBox(width: 8),
                StatusBadge.aktif(branch.status),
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
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _buildChip('$produk produk'),
                _buildChip('$stok unit'),
                if (branch.aktif)
                  TextButton.icon(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AdminBranchStockScreen(
                            branch: branch,
                          ),
                        ),
                      );

                      if (mounted) await _load();
                    },
                    icon: const Icon(Icons.warehouse_outlined, size: 16),
                    label: Text(
                      'Kelola Stok',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.accentStrong,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                TextButton.icon(
                  onPressed: () => _openForm(branch: branch),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: Text(
                    'Edit',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.greyDark,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _setStatus(branch, aktif: !branch.aktif),
                  icon: Icon(
                    branch.aktif
                        ? Icons.power_settings_new_rounded
                        : Icons.restart_alt_rounded,
                    size: 16,
                  ),
                  label: Text(
                    branch.aktif ? 'Nonaktifkan' : 'Aktifkan',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: branch.aktif
                        ? AppTheme.errorRed
                        : AppTheme.successGreen,
                    visualDensity: VisualDensity.compact,
                  ),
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
        color: AppTheme.canvas,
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
        color: AppTheme.accentSoft,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: AppTheme.accentLine),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppTheme.accentStrong,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Cabang nonaktif tidak muncul di aplikasi customer, tetapi tetap '
              'terlihat di sini dan bisa diaktifkan kembali. Riwayat '
              'penyewaan dan stoknya tidak dihapus.',
              style: GoogleFonts.poppins(
                fontSize: 10,
                height: 1.5,
                color: AppTheme.accentStrong,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
