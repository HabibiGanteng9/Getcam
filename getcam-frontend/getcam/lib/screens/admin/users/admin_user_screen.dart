import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/admin_user_model.dart';
import '../../../services/admin_service.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/admin/admin_confirm_dialog.dart';
import '../../../widgets/admin/admin_page_header.dart';
import '../../../widgets/admin/admin_search_field.dart';
import '../../../widgets/admin/admin_state_view.dart';

/// Manajemen pengguna: daftar akun, cari, filter role, lihat detail, dan ubah
/// role lewat `GET /api/users`, `GET /api/users/:id`, `PUT /api/users/:id/role`.
///
/// Akun tidak bisa dihapus/dinonaktifkan: tabel `users` tidak punya kolom
/// status, dan `rentals_ibfk_1` melarang penghapusan user yang punya riwayat.
class AdminUserScreen extends StatefulWidget {
  const AdminUserScreen({super.key});

  @override
  State<AdminUserScreen> createState() => _AdminUserScreenState();
}

class _AdminUserScreenState extends State<AdminUserScreen> {
  final AdminService _service = AdminService();

  List<AdminUser> _users = [];
  bool _isLoading = true;
  String? _error;

  String _search = '';
  String _roleFilter = 'semua';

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
      final users = await _service.getUsers();

      if (!mounted) return;

      setState(() {
        _users = users;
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

  List<AdminUser> get _filtered {
    final keyword = _search.trim().toLowerCase();

    return _users.where((user) {
      if (_roleFilter != 'semua' && user.role.toLowerCase() != _roleFilter) {
        return false;
      }
      if (keyword.isEmpty) return true;

      return user.username.toLowerCase().contains(keyword) ||
          user.email.toLowerCase().contains(keyword);
    }).toList();
  }

  Future<void> _openDetail(AdminUser user) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _AdminUserDetailScreen(user: user)),
    );

    if (changed == true) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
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
    final totalAdmin = _users.where((user) => user.isAdmin).length;

    return RefreshIndicator(
      color: AppTheme.accentStrong,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          AdminPageHeader(
            title: 'Manajemen Pengguna',
            subtitle: '${_users.length} akun · $totalAdmin administrator',
          ),
          const SizedBox(height: 16),
          AdminSearchField(
            hint: 'Cari username atau email',
            value: _search,
            onChanged: (value) => setState(() => _search = value),
          ),
          const SizedBox(height: 10),
          AdminFilterChips(
            options: const ['semua', 'customer', 'admin'],
            selected: _roleFilter,
            onSelected: (value) => setState(() => _roleFilter = value),
            labelBuilder: (value) => value == 'semua'
                ? 'Semua'
                : value == 'admin'
                    ? 'Administrator'
                    : 'Customer',
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Text(
                _users.isEmpty
                    ? 'Belum ada pengguna terdaftar.'
                    : 'Tidak ada pengguna yang cocok dengan filter.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppTheme.greyDark,
                ),
              ),
            )
          else
            ...filtered.map(_buildUserCard),
          const SizedBox(height: 8),
          _buildNote(
            'Akun tidak dapat dihapus atau dinonaktifkan karena backend belum '
            'memiliki kolom status akun. Yang tersedia: lihat detail dan ubah '
            'role.',
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(AdminUser user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openDetail(user),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: user.isAdmin
                      ? AppTheme.accentStrong.withValues(alpha: 0.12)
                      : AppTheme.canvas,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  user.inisial,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: user.isAdmin ? AppTheme.accentStrong : AppTheme.greyDark,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.username,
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
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: AppTheme.greyDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${user.totalRental} penyewaan · '
                      '${Formatters.tanggalSingkat(user.createdAt)}',
                      style: GoogleFonts.poppins(
                        fontSize: 9,
                        color: AppTheme.grey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: user.isAdmin
                      ? AppTheme.accentStrong.withValues(alpha: 0.1)
                      : AppTheme.canvas,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  user.isAdmin ? 'Admin' : 'Customer',
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: user.isAdmin ? AppTheme.accentStrong : AppTheme.greyDark,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppTheme.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNote(String text) {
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
              text,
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

/// Detail satu pengguna: profil, ringkasan penyewaan, dan aksi ubah role.
class _AdminUserDetailScreen extends StatefulWidget {
  final AdminUser user;

  const _AdminUserDetailScreen({required this.user});

  @override
  State<_AdminUserDetailScreen> createState() => _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends State<_AdminUserDetailScreen> {
  final AdminService _service = AdminService();

  AdminUser? _user;
  AdminUserSummary? _ringkasan;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  AdminUser get _current => _user ?? widget.user;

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
      final result = await _service.getUserDetail(widget.user.id);

      if (!mounted) return;

      setState(() {
        _user = result.user;
        _ringkasan = result.ringkasan;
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

  Future<void> _changeRole() async {
    final targetRole = _current.isAdmin ? 'customer' : 'admin';
    final labelTarget = targetRole == 'admin' ? 'Administrator' : 'Customer';

    final confirmed = await AdminConfirmDialog.show(
      context,
      title: 'Ubah Role Pengguna?',
      message:
          'Role ${_current.username} akan diubah menjadi $labelTarget. '
          'Pengguna perlu login ulang agar perubahan berlaku.',
      confirmLabel: 'Ubah Role',
      note: 'Backend menolak perubahan pada akun sendiri dan pada admin '
          'terakhir agar panel tidak terkunci.',
    );

    if (!confirmed || !mounted) return;

    setState(() => _isSaving = true);

    try {
      await _service.updateUserRole(id: _current.id, role: targetRole);

      if (!mounted) return;

      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Role ${_current.username} diubah menjadi $labelTarget.',
            style: GoogleFonts.poppins(fontSize: 12),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );

      await _load();
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSaving = false);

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
    final user = _current;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {},
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          backgroundColor: AppTheme.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Detail Pengguna',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildProfileCard(user),
            const SizedBox(height: 16),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _buildErrorCard()
            else if (_ringkasan != null) ...[
              _buildSummaryCard(_ringkasan!),
              const SizedBox(height: 16),
            ],
            _buildRoleCard(user),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard(AdminUser user) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppTheme.accentStrong.withValues(alpha: 0.12),
                child: Text(
                  user.inisial,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.accentStrong,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primary,
                      ),
                    ),
                    Text(
                      user.email,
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
          const Divider(height: 26),
          _buildRow('No. HP', user.noHp ?? '-'),
          _buildRow('Alamat', user.alamat ?? '-'),
          _buildRow('Terdaftar', Formatters.tanggalWaktu(user.createdAt)),
          _buildRow('Total Penyewaan', '${user.totalRental} transaksi'),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(AdminUserSummary ringkasan) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ringkasan Penyewaan',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildMiniStat('${ringkasan.totalRental}', 'Total'),
              _buildMiniStat('${ringkasan.rentalAktif}', 'Berjalan'),
              _buildMiniStat('${ringkasan.rentalSelesai}', 'Selesai'),
            ],
          ),
          const Divider(height: 24),
          _buildRow('Total Belanja', Formatters.rupiah(ringkasan.totalBelanja)),
          _buildRow(
            'Total Denda',
            Formatters.rupiah(ringkasan.totalDenda),
            color: ringkasan.totalDenda > 0 ? AppTheme.errorRed : null,
          ),
        ],
      ),
    );
  }

  Widget _buildRoleCard(AdminUser user) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hak Akses',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            user.isAdmin
                ? 'Akun ini dapat membuka panel admin.'
                : 'Akun ini hanya dapat berbelanja sebagai customer.',
            style: GoogleFonts.poppins(
              fontSize: 10,
              height: 1.5,
              color: AppTheme.greyDark,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _changeRole,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    user.isAdmin ? AppTheme.greyDark : AppTheme.accentStrong,
                foregroundColor: AppTheme.white,
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.white,
                      ),
                    )
                  : Icon(
                      user.isAdmin
                          ? Icons.person_outline_rounded
                          : Icons.admin_panel_settings_outlined,
                      size: 18,
                    ),
              label: Text(
                _isSaving
                    ? 'Menyimpan...'
                    : 'Jadikan ${user.isAdmin ? 'Customer' : 'Administrator'}',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppTheme.dangerLine),
      ),
      child: Column(
        children: [
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppTheme.errorRed,
            ),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.canvas,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 9,
              color: AppTheme.greyDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: AppTheme.greyDark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color ?? AppTheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
