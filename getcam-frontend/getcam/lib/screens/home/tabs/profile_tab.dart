import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/user_model.dart';
import '../../../widgets/common/app_card.dart';
import '../../../widgets/common/app_button.dart';
import '../../../widgets/customer/app_top_bar.dart';
import '../../profile/edit_profile_screen.dart';

/// Tab profil: identitas akun, cabang aktif, pintasan pengaturan, dan keluar.
class ProfileTab extends StatelessWidget {
  final User user;
  final String? branchName;
  final Future<void> Function() onPickBranch;
  final Future<void> Function(User user) onUserUpdated;
  final Future<void> Function() onLogout;
  final VoidCallback? onOpenAdmin;

  const ProfileTab({
    super.key,
    required this.user,
    required this.branchName,
    required this.onPickBranch,
    required this.onUserUpdated,
    required this.onLogout,
    this.onOpenAdmin,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        const CustomerPageHeader(title: 'Profil'),
        const SizedBox(height: 16),
        _buildIdentityCard(),
        const SizedBox(height: 12),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              AppInfoRow(
                label: 'Cabang aktif',
                value: branchName ?? 'Belum dipilih',
                strong: branchName != null,
                trailing: TextButton(
                  onPressed: onPickBranch,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(branchName == null ? 'Pilih' : 'Ganti'),
                ),
              ),
              const Divider(height: 1, color: AppTheme.line),
              AppInfoRow(
                label: 'Peran',
                value: user.role.toLowerCase() == 'admin' ? 'Admin' : 'Penyewa',
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Pengaturan', style: AppTheme.titleSection),
        const SizedBox(height: 10),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _MenuTile(
                icon: Icons.person_outline_rounded,
                label: 'Edit Profil',
                onTap: () => _openEditProfile(context),
              ),
              const Divider(height: 1, color: AppTheme.line),
              _MenuTile(
                icon: Icons.storefront_outlined,
                label: 'Ganti Cabang',
                onTap: onPickBranch,
              ),
              if (onOpenAdmin != null) ...[
                const Divider(height: 1, color: AppTheme.line),
                _MenuTile(
                  icon: Icons.dashboard_outlined,
                  label: 'Panel Admin',
                  onTap: () => onOpenAdmin!(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        AppButton.secondary(
          label: 'Keluar',
          icon: Icons.logout_rounded,
          destructive: true,
          onPressed: () => _confirmLogout(context),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            'GetCam · Penyewaan kamera per hari',
            style: AppTheme.caption,
          ),
        ),
      ],
    );
  }

  Widget _buildIdentityCard() {
    final initial = user.username.isNotEmpty
        ? user.username[0].toUpperCase()
        : 'U';

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppTheme.accentSoft,
              shape: BoxShape.circle,
            ),
            child: Text(
              initial,
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppTheme.accentStrong,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openEditProfile(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);

    final updated = await Navigator.of(context).push<User>(
      MaterialPageRoute(builder: (_) => EditProfileScreen(user: user)),
    );

    if (updated == null) return;

    await onUserUpdated(updated);

    messenger.showSnackBar(
      const SnackBar(content: Text('Profil berhasil diperbarui')),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        ),
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Anda perlu masuk kembali untuk melihat riwayat dan menyewa.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorRed),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await onLogout();
    }
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 19, color: AppTheme.inkSoft),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.ink,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: AppTheme.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
