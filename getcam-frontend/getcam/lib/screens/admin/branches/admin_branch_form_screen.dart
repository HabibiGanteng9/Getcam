import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/branch_model.dart';
import '../../../services/admin_service.dart';
import '../../../widgets/admin/admin_page_header.dart';

/// Form tambah / edit cabang.
class AdminBranchFormScreen extends StatefulWidget {
  final BranchModel? branch;

  const AdminBranchFormScreen({super.key, this.branch});

  bool get isEdit => branch != null;

  @override
  State<AdminBranchFormScreen> createState() => _AdminBranchFormScreenState();
}

class _AdminBranchFormScreenState extends State<AdminBranchFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = AdminService();

  late final TextEditingController _namaController;
  late final TextEditingController _alamatController;
  late final TextEditingController _noHpController;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _namaController = TextEditingController(text: widget.branch?.nama ?? '');
    _alamatController =
        TextEditingController(text: widget.branch?.alamat ?? '');
    _noHpController = TextEditingController(text: widget.branch?.noHp ?? '');
  }

  @override
  void dispose() {
    _namaController.dispose();
    _alamatController.dispose();
    _noHpController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);

    try {
      if (widget.isEdit) {
        await _service.updateBranch(
          id: widget.branch!.id,
          nama: _namaController.text.trim(),
          alamat: _alamatController.text.trim(),
          noHp: _noHpController.text.trim(),
          // Jangan mengubah status saat hanya menyunting data cabang.
          status: widget.branch!.status,
        );
      } else {
        await _service.createBranch(
          nama: _namaController.text.trim(),
          alamat: _alamatController.text.trim(),
          noHp: _noHpController.text.trim(),
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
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
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          widget.isEdit ? 'Edit Cabang' : 'Tambah Cabang',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.primary,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AdminPageHeader(
              title: widget.isEdit ? widget.branch!.nama : 'Cabang Baru',
              subtitle: 'Lengkapi informasi cabang GetCam.',
            ),
            const SizedBox(height: 20),
            _buildField(
              controller: _namaController,
              label: 'Nama Cabang',
              hint: 'Contoh: GetCam Bandung',
              maxLength: 100,
            ),
            const SizedBox(height: 14),
            _buildField(
              controller: _alamatController,
              label: 'Alamat',
              hint: 'Alamat lengkap cabang',
              maxLines: 3,
            ),
            const SizedBox(height: 14),
            _buildField(
              controller: _noHpController,
              label: 'Nomor Telepon',
              hint: 'Contoh: 081234567890',
              keyboardType: TextInputType.phone,
              maxLength: 20,
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.white,
                        ),
                      )
                    : Text(
                        widget.isEdit ? 'Simpan Perubahan' : 'Simpan Cabang',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
    int? maxLength,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboardType,
      style: GoogleFonts.poppins(fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: '',
        labelStyle: GoogleFonts.poppins(
          fontSize: 12,
          color: AppTheme.greyDark,
        ),
        hintStyle: GoogleFonts.poppins(fontSize: 12, color: AppTheme.grey),
        filled: true,
        fillColor: AppTheme.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          borderSide: const BorderSide(color: AppTheme.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          borderSide: const BorderSide(color: AppTheme.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          borderSide: const BorderSide(color: AppTheme.accentStrong, width: 1.5),
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return '$label wajib diisi';
        }
        if (maxLength != null && value.trim().length > maxLength) {
          return 'Maksimal $maxLength karakter';
        }
        return null;
      },
    );
  }
}
