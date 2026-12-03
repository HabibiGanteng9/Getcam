import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/branch_service.dart';
import '../admin/admin_shell.dart';
import '../auth/login_screen.dart';
import '../branches/branch_picker_screen.dart';
import 'tabs/catalog_tab.dart';
import 'tabs/home_tab.dart';
import 'tabs/profile_tab.dart';
import 'tabs/rentals_tab.dart';

/// Kerangka utama aplikasi customer: empat tab + navigasi bawah.
///
/// Isi tiap tab ada di `tabs/`, dan pemilihan cabang punya layar sendiri.
/// Yang diurus di sini hanya keadaan bersama: cabang terpilih, pengguna
/// aktif, dan penyegaran daftar riwayat.
class HomeScreen extends StatefulWidget {
  final User user;

  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _authService = AuthService();
  final _branchService = BranchService();
  final _catalogKey = GlobalKey<CatalogTabState>();

  late User _user = widget.user;

  int _selectedIndex = 0;
  int _rentalRefreshTrigger = 0;

  String? _branchId;
  String? _branchName;
  bool _isLoadingBranch = true;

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
      _branchId = branchId;
      _branchName = branchName;
      _isLoadingBranch = false;
    });
  }

  /// Membuka layar pilih cabang. Bila berganti, filter katalog direset
  /// karena kategori tiap cabang berbeda.
  Future<void> _pickBranch() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BranchPickerScreen(selectedBranchId: _branchId),
      ),
    );

    if (changed != true || !mounted) return;

    final branchId = await _branchService.getSelectedBranchId();
    final branchName = await _branchService.getSelectedBranchName();

    if (!mounted) return;

    setState(() {
      _branchId = branchId;
      _branchName = branchName;
    });

    _catalogKey.currentState?.resetFilters();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Cabang dipilih: ${branchName ?? '-'}')),
    );
  }

  void _openCatalog() {
    setState(() => _selectedIndex = 1);
  }

  /// Membuka katalog dengan kategori tertentu sudah terpilih.
  void _openCatalogWithCategory(String category) {
    setState(() => _selectedIndex = 1);
    _catalogKey.currentState?.selectCategory(category);
  }

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
      if (index == 2) _rentalRefreshTrigger++;
    });
  }

  Future<void> _handleUserUpdated(User updated) async {
    if (!mounted) return;
    setState(() => _user = updated);
  }

  Future<void> _handleLogout() async {
    await _authService.logout();
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  /// Admin yang sedang memakai mode customer bisa kembali ke panel admin.
  void _openAdminPanel() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => AdminShell(user: _user)),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingBranch) {
      return const Scaffold(
        backgroundColor: AppTheme.canvas,
        body: Center(
          child: SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            HomeTab(
              user: _user,
              branchId: _branchId,
              branchName: _branchName,
              onPickBranch: _pickBranch,
              onOpenCatalog: _openCatalog,
              onOpenCategory: _openCatalogWithCategory,
            ),
            CatalogTab(
              key: _catalogKey,
              user: _user,
              branchId: _branchId,
              branchName: _branchName,
              onPickBranch: _pickBranch,
            ),
            RentalsTab(refreshTrigger: _rentalRefreshTrigger),
            ProfileTab(
              user: _user,
              branchName: _branchName,
              onPickBranch: _pickBranch,
              onUserUpdated: _handleUserUpdated,
              onLogout: _handleLogout,
              onOpenAdmin:
                  _user.role.toLowerCase() == 'admin' ? _openAdminPanel : null,
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              _NavItem(
                label: 'Beranda',
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                selected: _selectedIndex == 0,
                onTap: () => _selectTab(0),
              ),
              _NavItem(
                label: 'Katalog',
                icon: Icons.grid_view_outlined,
                activeIcon: Icons.grid_view_rounded,
                selected: _selectedIndex == 1,
                onTap: () => _selectTab(1),
              ),
              _NavItem(
                label: 'Riwayat',
                icon: Icons.receipt_long_outlined,
                activeIcon: Icons.receipt_long_rounded,
                selected: _selectedIndex == 2,
                onTap: () => _selectTab(2),
              ),
              _NavItem(
                label: 'Profil',
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                selected: _selectedIndex == 3,
                onTap: () => _selectTab(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.accentStrong : AppTheme.muted;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? activeIcon : icon, size: 22, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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
