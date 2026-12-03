import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/customer/app_top_bar.dart';

/// Menyunting nama, nomor HP, dan alamat pengguna yang sedang masuk.
///
/// Email tidak bisa diubah di sini karena dipakai untuk masuk; layar ini
/// menjelaskannya alih-alih menampilkan kolom yang tidak berfungsi.
class EditProfileScreen extends StatefulWidget {
  final User user;

  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();

  final _usernameController = TextEditingController();
  final _noHpController = TextEditingController();
  final _alamatController = TextEditingController();

  bool _isLoadingProfile = true;
  bool _isSaving = false;
  String? _loadError;
  String? _error;

  @override
  void initState() {
    super.initState();
    _usernameController.text = widget.user.username;
    _loadProfile();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _noHpController.dispose();
    _alamatController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoadingProfile = true;
      _loadError = null;
    });

    try {
      final profile = await _authService.getProfile();
      if (!mounted) return;
      setState(() {
        _usernameController.text = profile.username;
        _noHpController.text = profile.noHp ?? '';
        _alamatController.text = profile.alamat ?? '';
        _isLoadingProfile = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString().replaceFirst('Exception: ', '');
        _isLoadingProfile = false;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final profile = await _authService.updateProfile(
        username: _usernameController.text.trim(),
        noHp: _noHpController.text.trim(),
        alamat: _alamatController.text.trim(),
      );

      if (!mounted) return;

      setState(() => _isSaving = false);

      Navigator.of(context).pop(profile.toUser());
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
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: const AppTopBar(title: 'Edit Profil'),
      body: _isLoadingProfile
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? _buildLoadError()
              : _buildForm(),
    );
  }

  Widget _buildLoadError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 32,
              color: AppTheme.errorRed,
            ),
            const SizedBox(height: 12),
            Text(
              _loadError!,
              textAlign: TextAlign.center,
              style: AppTheme.body,
            ),
            const SizedBox(height: 16),
            AppButton(
              label: 'Coba Lagi',
              onPressed: _loadProfile,
              expanded: false,
              icon: Icons.refresh_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Data Akun', style: AppTheme.titleSection),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Nama pengguna',
                  controller: _usernameController,
                  required: true,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return 'Nama pengguna wajib diisi';
                    if (text.length < 3) return 'Minimal 3 karakter';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Nomor HP',
                  hint: '08xxxxxxxxxx',
                  controller: _noHpController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    final digits =
                        (value ?? '').replaceAll(RegExp(r'\D'), '');
                    if (digits.isNotEmpty && digits.length < 9) {
                      return 'Nomor HP tidak valid';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Alamat',
                  hint: 'Alamat pengambilan atau penagihan',
                  controller: _alamatController,
                  maxLines: 3,
                  textInputAction: TextInputAction.newline,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            color: AppTheme.canvas,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: AppTheme.muted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Email dipakai untuk masuk dan tidak dapat diubah dari '
                    'sini. Hubungi admin bila perlu menggantinya.',
                    style: AppTheme.caption,
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.dangerSoft,
                borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                border: Border.all(
                  color: AppTheme.errorRed.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: AppTheme.errorRed,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppTheme.errorRed,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          AppButton(
            label: 'Simpan Perubahan',
            onPressed: _save,
            isLoading: _isSaving,
          ),
        ],
      ),
    );
  }
}
