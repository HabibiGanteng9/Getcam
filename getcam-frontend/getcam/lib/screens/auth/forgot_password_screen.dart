import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/customer/app_top_bar.dart';
import '../../widgets/customer/brand_logo.dart';

/// Alur lupa password dua langkah.
///
/// Langkah 1 memastikan email terdaftar, langkah 2 memverifikasi nomor HP
/// yang tersimpan saat pendaftaran lalu menyimpan password baru. Backend
/// belum punya layanan email, jadi verifikasi memakai nomor HP.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _noHpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _authService = AuthService();

  /// `1` = masukkan email, `2` = verifikasi + password baru.
  int _step = 1;

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _berhasil = false;

  String? _errorMessage;
  String? _phoneHint;

  @override
  void dispose() {
    _emailController.dispose();
    _noHpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _kirimEmail() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await _authService.forgotPassword(
      email: _emailController.text.trim(),
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;

      if (response.isSuccess) {
        _step = 2;
        _phoneHint = response.phoneHint;
      } else {
        _errorMessage = response.message;
      }
    });
  }

  Future<void> _simpanPassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await _authService.resetPassword(
      email: _emailController.text.trim(),
      noHp: _noHpController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;

      if (response.isSuccess) {
        _berhasil = true;
      } else {
        _errorMessage = response.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppTopBar(
        title: 'Lupa Password',
        showDivider: !_berhasil,
        leading: _berhasil
            ? const SizedBox.shrink()
            : null,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _berhasil ? _buildBerhasil() : _buildForm(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: BrandLogo(fontSize: 26)),
          const SizedBox(height: 22),
          Text(
            _step == 1 ? 'Lupa Password?' : 'Buat Password Baru',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _step == 1
                ? 'Masukkan email akun GetCam Anda. Kami akan memverifikasi '
                    'kepemilikan akun lewat nomor HP terdaftar.'
                : 'Masukkan nomor HP yang terdaftar'
                    '${_phoneHint == null ? '' : ' ($_phoneHint)'} '
                    'lalu tentukan password baru.',
            style: AppTheme.body,
          ),
          const SizedBox(height: 20),
          if (_errorMessage != null) ...[
            _buildErrorMessage(_errorMessage!),
            const SizedBox(height: 14),
          ],
          if (_step == 1)
            AppTextField(
              label: 'Email',
              hint: 'nama@email.com',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _kirimEmail(),
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) return 'Email wajib diisi';
                if (!RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$')
                    .hasMatch(email)) {
                  return 'Format email tidak valid';
                }
                return null;
              },
            )
          else ...[
            AppTextField(
              label: 'Nomor HP terdaftar',
              hint: '08xxxxxxxxxx',
              controller: _noHpController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final digits =
                    (value ?? '').replaceAll(RegExp(r'\D'), '');
                if (digits.isEmpty) return 'Nomor HP wajib diisi';
                if (digits.length < 9) return 'Nomor HP tidak valid';
                return null;
              },
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Password baru',
              hint: 'Minimal 6 karakter',
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              suffixIcon: _buildVisibilityToggle(
                obscure: _obscurePassword,
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Password baru wajib diisi';
                }
                if (value.length < 6) {
                  return 'Password minimal 6 karakter';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Ulangi password baru',
              hint: 'Ketik ulang password',
              controller: _confirmController,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _simpanPassword(),
              suffixIcon: _buildVisibilityToggle(
                obscure: _obscureConfirm,
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Ulangi password baru';
                }
                if (value != _passwordController.text) {
                  return 'Password tidak sama';
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: 24),
          AppButton(
            label: _step == 1 ? 'Lanjutkan' : 'Simpan Password',
            onPressed: _step == 1 ? _kirimEmail : _simpanPassword,
            isLoading: _isLoading,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _isLoading
                ? null
                : () => Navigator.of(context).pop(false),
            child: Text(
              'Kembali ke halaman masuk',
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppTheme.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBerhasil() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: AppTheme.successSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 40,
              color: AppTheme.successGreen,
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Password berhasil diubah',
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppTheme.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Silakan masuk kembali menggunakan password baru Anda.',
          textAlign: TextAlign.center,
          style: AppTheme.body,
        ),
        const SizedBox(height: 28),
        AppButton(
          label: 'Kembali ke Halaman Masuk',
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }

  Widget _buildErrorMessage(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.dangerSoft,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: AppTheme.errorRed.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AppTheme.errorRed,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                height: 1.5,
                color: AppTheme.errorRed,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisibilityToggle({
    required bool obscure,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      tooltip: obscure ? 'Tampilkan password' : 'Sembunyikan password',
      icon: Icon(
        obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        color: AppTheme.muted,
        size: 20,
      ),
      onPressed: onPressed,
    );
  }
}
