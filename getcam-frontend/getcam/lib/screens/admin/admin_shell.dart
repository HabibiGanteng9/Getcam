import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';
import '../home/home_screen.dart';
import 'branches/admin_branch_screen.dart';
import 'categories/admin_category_screen.dart';
import 'dashboard/admin_dashboard_screen.dart';
import 'fines/admin_fine_screen.dart';
import 'products/admin_product_list_screen.dart';
import 'rentals/admin_rental_list_screen.dart';
import 'users/admin_user_screen.dart';

/// Satu entri menu pada navigasi admin.
class _AdminMenu {
  final String label;
  final IconData icon;
  final Widget Function() builder;

  const _AdminMenu(this.label, this.icon, this.builder);
}

/// Kerangka dashboard admin.
///
/// Lebar >= 900px memakai `NavigationRail`, di bawahnya memakai `Drawer`.
class AdminShell extends StatefulWidget {
  final User user;

  const AdminShell({super.key, required this.user});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;

  /// Layar yang sudah pernah dibuka, agar tidak dibangun ulang.
  final Map<int, Widget> _pages = {};
  final Set<int> _visited = {0};

  late final List<_AdminMenu> _menus = [
    _AdminMenu('Dashboard', Icons.dashboard_outlined,
        () => AdminDashboardScreen(user: widget.user)),
    _AdminMenu('Produk', Icons.inventory_2_outlined,
        () => const AdminProductListScreen()),
    _AdminMenu('Kategori', Icons.category_outlined,
        () => const AdminCategoryScreen()),
    _AdminMenu('Cabang & Stok', Icons.storefront_outlined,
        () => const AdminBranchScreen()),
    _AdminMenu('Pengguna', Icons.people_outline_rounded,
        () => const AdminUserScreen()),
    _AdminMenu('Penyewaan', Icons.receipt_long_outlined,
        () => const AdminRentalListScreen()),
    _AdminMenu('Denda', Icons.gavel_rounded, () => const AdminFineScreen()),
  ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    final body = _buildBody();

    if (isWide) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        body: Row(
          children: [
            _buildRail(),
            const VerticalDivider(width: 1, color: AppTheme.line),
            Expanded(child: SafeArea(child: body)),
          ],
        ),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppTheme.background,
      drawer: Drawer(
        backgroundColor: AppTheme.surface,
        child: SafeArea(child: _buildDrawerContent()),
      ),
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Text(
          _menus[_selectedIndex].label,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.primary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Mode Customer',
            icon: const Icon(Icons.person_outline_rounded),
            onPressed: _openCustomerMode,
          ),
        ],
      ),
      body: SafeArea(child: body),
    );
  }

  /// Hanya membangun layar yang pernah dibuka.
  ///
  /// `IndexedStack` biasa akan membuat ketujuh layar sekaligus, sehingga
  /// dashboard admin memicu belasan request API pada saat pertama dibuka.
  Widget _buildBody() {
    final visited = _visited.toList()..sort();

    return IndexedStack(
      index: visited.indexOf(_selectedIndex),
      children: visited.map((index) {
        return _pages.putIfAbsent(index, () => _menus[index].builder());
      }).toList(),
    );
  }

  Widget _buildRail() {
    return NavigationRail(
      backgroundColor: AppTheme.surface,
      selectedIndex: _selectedIndex,
      onDestinationSelected: (index) => setState(() {
        _selectedIndex = index;
        _visited.add(index);
      }),
      labelType: NavigationRailLabelType.all,
      destinations: _menus.map((menu) {
        return NavigationRailDestination(
          icon: Icon(menu.icon, size: 22),
          label: Text(menu.label),
        );
      }).toList(),
      indicatorColor: AppTheme.accentStrong.withValues(alpha: 0.12),
      selectedIconTheme: const IconThemeData(color: AppTheme.accentStrong, size: 22),
      unselectedIconTheme:
          const IconThemeData(color: AppTheme.grey, size: 22),
      selectedLabelTextStyle: GoogleFonts.poppins(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppTheme.accentStrong,
      ),
      unselectedLabelTextStyle: GoogleFonts.poppins(
        fontSize: 11,
        color: AppTheme.greyDark,
      ),
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'GETCAM',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppTheme.primary,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Admin',
              style: GoogleFonts.poppins(
                fontSize: 9,
                color: AppTheme.grey,
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, indent: 12, endIndent: 12),
          ],
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          IconButton(
            tooltip: 'Mode Customer',
            onPressed: _openCustomerMode,
            icon: const Icon(
              Icons.storefront_outlined,
              color: AppTheme.greyDark,
            ),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _confirmLogout,
            icon: const Icon(
              Icons.logout_rounded,
              color: AppTheme.errorRed,
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildDrawerContent() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppTheme.accentStrong.withValues(alpha: 0.12),
                child: Text(
                  widget.user.username.isNotEmpty
                      ? widget.user.username[0].toUpperCase()
                      : 'A',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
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
                      widget.user.username,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primary,
                      ),
                    ),
                    Text(
                      'Administrator',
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
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: _menus.length,
            itemBuilder: (context, index) {
              final menu = _menus[index];
              final selected = index == _selectedIndex;

              return ListTile(
                dense: true,
                selected: selected,
                selectedTileColor: AppTheme.accentStrong.withValues(alpha: 0.08),
                leading: Icon(
                  menu.icon,
                  size: 20,
                  color: selected ? AppTheme.accentStrong : AppTheme.greyDark,
                ),
                title: Text(
                  menu.label,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight:
                        selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? AppTheme.accentStrong : AppTheme.primary,
                  ),
                ),
                onTap: () {
                  setState(() {
                    _selectedIndex = index;
                    _visited.add(index);
                  });
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
        const Divider(height: 1),
        ListTile(
          dense: true,
          leading: const Icon(Icons.storefront_outlined,
              size: 20, color: AppTheme.greyDark),
          title: Text(
            'Mode Customer',
            style: GoogleFonts.poppins(fontSize: 12),
          ),
          onTap: () {
            Navigator.pop(context);
            _openCustomerMode();
          },
        ),
        ListTile(
          dense: true,
          leading: const Icon(Icons.logout_rounded,
              size: 20, color: AppTheme.errorRed),
          title: Text(
            'Keluar',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppTheme.errorRed,
            ),
          ),
          onTap: () {
            Navigator.pop(context);
            _confirmLogout();
          },
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  void _openCustomerMode() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => HomeScreen(user: widget.user)),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        ),
        title: Text(
          'Keluar dari Akun?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        content: Text(
          'Anda yakin ingin keluar dari akun admin?',
          style: GoogleFonts.poppins(color: AppTheme.greyDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('Batal', style: GoogleFonts.poppins()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              foregroundColor: AppTheme.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusBadge),
              ),
            ),
            child: Text('Keluar', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await AuthService().logout();
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}
