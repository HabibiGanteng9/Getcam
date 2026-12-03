import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../config/theme.dart';
import '../../../models/admin_product_model.dart';
import '../../../models/branch_model.dart';
import '../../../models/category_model.dart';
import '../../../services/admin_service.dart';
import '../../../services/image_url.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/admin/admin_page_header.dart';

/// Form tambah / edit produk.
///
/// Backend `PUT /products/:id` mewajibkan seluruh field terisi, termasuk
/// `foto_product`. Karena itu URL foto lama selalu dikirim ulang agar tidak
/// terhapus saat menyimpan perubahan.
class AdminProductFormScreen extends StatefulWidget {
  final AdminProduct? product;
  final List<CategoryModel> categories;
  final List<BranchModel> branches;

  const AdminProductFormScreen({
    super.key,
    this.product,
    required this.categories,
    required this.branches,
  });

  bool get isEdit => product != null;

  @override
  State<AdminProductFormScreen> createState() => _AdminProductFormScreenState();
}

class _AdminProductFormScreenState extends State<AdminProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = AdminService();
  final _picker = ImagePicker();

  late final TextEditingController _namaController;
  late final TextEditingController _hargaController;
  late final TextEditingController _deskripsiController;

  int? _categoryId;
  String _status = 'active';
  String? _fotoUrl;

  // Hanya dipakai saat membuat produk baru: produk wajib punya stok di
  // minimal satu cabang agar muncul di katalog.
  int? _branchId;
  final _stokController = TextEditingController(text: '1');

  bool _isSaving = false;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();

    final product = widget.product;

    _namaController = TextEditingController(text: product?.nama ?? '');
    _hargaController = TextEditingController(
      text: product == null ? '' : Formatters.toInt(product.hargaSewa).toString(),
    );
    _deskripsiController =
        TextEditingController(text: product?.deskripsi ?? '');
    _fotoUrl = product?.fotoProduct;

    _categoryId = product?.categoryId;
    if (_categoryId == null && widget.categories.isNotEmpty) {
      _categoryId = widget.categories.first.id;
    }

    _status = product?.status ?? 'active';

    if (widget.branches.isNotEmpty) {
      _branchId = widget.branches.first.id;
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    _deskripsiController.dispose();
    _stokController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_isUploading) return;

    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );

      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();

      // Backend membatasi ukuran file 2 MB.
      if (bytes.length > 2 * 1024 * 1024) {
        if (!mounted) return;
        _showMessage('Ukuran gambar maksimal 2 MB');
        return;
      }

      setState(() => _isUploading = true);

      final url = await _service.uploadProductImage(
        bytes: bytes,
        filename: picked.name,
      );

      if (!mounted) return;

      setState(() {
        _fotoUrl = url;
        _isUploading = false;
      });

      _showMessage('Foto berhasil diunggah');
    } catch (e) {
      if (!mounted) return;

      setState(() => _isUploading = false);
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;

    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_categoryId == null) {
      _showMessage('Pilih kategori produk');
      return;
    }

    if (!widget.isEdit && _branchId == null) {
      _showMessage('Pilih cabang tempat produk akan disimpan');
      return;
    }

    setState(() => _isSaving = true);

    final nama = _namaController.text.trim();
    final harga = Formatters.toDouble(_hargaController.text);
    final deskripsi = _deskripsiController.text.trim();

    try {
      if (widget.isEdit) {
        await _service.updateProduct(
          id: widget.product!.id,
          categoryId: _categoryId!,
          nama: nama,
          deskripsi: deskripsi.isEmpty ? null : deskripsi,
          hargaSewa: harga,
          fotoProduct: _fotoUrl,
          status: _status,
        );

        if (!mounted) return;
        Navigator.pop(context, true);
        return;
      }

      final newId = await _service.createProduct(
        categoryId: _categoryId!,
        nama: nama,
        deskripsi: deskripsi.isEmpty ? null : deskripsi,
        hargaSewa: harga,
        fotoProduct: _fotoUrl,
      );

      if (newId <= 0) {
        throw const AdminApiException('ID produk baru tidak diterima server');
      }

      final stok = int.tryParse(_stokController.text.trim()) ?? 0;

      try {
        await _service.addProductToBranch(
          branchId: _branchId!,
          productId: newId,
          stok: stok < 0 ? 0 : stok,
        );
      } catch (e) {
        // Produk sudah terlanjur dibuat; jangan sampai admin mengira
        // semuanya berhasil tanpa stok di cabang mana pun.
        if (!mounted) return;

        setState(() => _isSaving = false);

        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            ),
            title: Text(
              'Produk dibuat, stok gagal disimpan',
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            content: Text(
              'Produk "$nama" sudah tersimpan, tetapi stok di cabang gagal '
              'ditambahkan:\n\n${e.toString().replaceFirst('Exception: ', '')}\n\n'
              'Tambahkan stok lewat menu Cabang & Stok agar produk muncul '
              'di katalog.',
              style: GoogleFonts.poppins(fontSize: 12, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );

        if (!mounted) return;
        Navigator.pop(context, true);
        return;
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSaving = false);
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(fontSize: 12)),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        ),
      ),
    );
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
          widget.isEdit ? 'Edit Produk' : 'Tambah Produk',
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
              title: widget.isEdit ? widget.product!.nama : 'Produk Baru',
              subtitle: widget.isEdit
                  ? 'Perbarui informasi produk.'
                  : 'Isi data produk lalu tentukan stok awal di cabang.',
            ),
            const SizedBox(height: 20),
            _buildPhotoSection(),
            const SizedBox(height: 20),
            _buildTextField(
              controller: _namaController,
              label: 'Nama Produk',
              hint: 'Contoh: Sony A7 III',
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama produk wajib diisi';
                }
                if (value.trim().length > 150) {
                  return 'Maksimal 150 karakter';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            _buildCategoryDropdown(),
            const SizedBox(height: 14),
            _buildTextField(
              controller: _hargaController,
              label: 'Harga Sewa per Hari',
              hint: 'Contoh: 150000',
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              prefixText: 'Rp ',
              validator: (value) {
                final harga = Formatters.toDouble(value);
                if (harga <= 0) {
                  return 'Harga harus lebih dari 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            _buildTextField(
              controller: _deskripsiController,
              label: 'Deskripsi (opsional)',
              hint: 'Kondisi, kelengkapan, atau catatan produk',
              maxLines: 4,
            ),
            const SizedBox(height: 14),
            if (widget.isEdit) _buildStatusDropdown(),
            if (!widget.isEdit) ...[
              const Divider(height: 32),
              _buildInitialStockSection(),
            ],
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
                        widget.isEdit ? 'Simpan Perubahan' : 'Simpan Produk',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    final hasPhoto = _fotoUrl != null && _fotoUrl!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppTheme.line),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
            child: Container(
              width: 84,
              height: 84,
              color: AppTheme.accentSoft,
              child: hasPhoto
                  ? Image.network(
                      resolveImageUrl(_fotoUrl)!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.broken_image_outlined,
                        color: AppTheme.grey,
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt_outlined,
                      color: AppTheme.accentStrong,
                      size: 30,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Foto Produk',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'JPG/PNG, maksimal 2 MB.',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: AppTheme.greyDark,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _isUploading ? null : _pickImage,
                  icon: _isUploading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.upload_rounded, size: 16),
                  label: Text(
                    _isUploading
                        ? 'Mengunggah...'
                        : hasPhoto
                            ? 'Ganti Foto'
                            : 'Pilih Foto',
                    style: GoogleFonts.poppins(fontSize: 11),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<int>(
      initialValue: _categoryId,
      isExpanded: true,
      style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.primary),
      decoration: _inputDecoration('Kategori'),
      items: widget.categories.map((category) {
        return DropdownMenuItem<int>(
          value: category.id,
          child: Text(
            category.nama,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(fontSize: 13),
          ),
        );
      }).toList(),
      onChanged: (value) => setState(() => _categoryId = value),
      validator: (value) => value == null ? 'Kategori wajib dipilih' : null,
    );
  }

  Widget _buildStatusDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _status,
      isExpanded: true,
      style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.primary),
      decoration: _inputDecoration('Status Produk'),
      items: const [
        DropdownMenuItem(value: 'active', child: Text('Aktif')),
        DropdownMenuItem(value: 'inactive', child: Text('Nonaktif')),
      ],
      onChanged: (value) {
        if (value != null) setState(() => _status = value);
      },
    );
  }

  Widget _buildInitialStockSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Stok Awal',
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Produk harus punya stok di minimal satu cabang agar tampil di '
          'katalog customer.',
          style: GoogleFonts.poppins(
            fontSize: 10,
            height: 1.4,
            color: AppTheme.greyDark,
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          initialValue: _branchId,
          isExpanded: true,
          style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.primary),
          decoration: _inputDecoration('Cabang'),
          items: widget.branches.map((branch) {
            return DropdownMenuItem<int>(
              value: branch.id,
              child: Text(
                branch.nama,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(fontSize: 13),
              ),
            );
          }).toList(),
          onChanged: (value) => setState(() => _branchId = value),
        ),
        const SizedBox(height: 14),
        _buildTextField(
          controller: _stokController,
          label: 'Jumlah Stok',
          hint: '1',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: (value) {
            final stok = int.tryParse(value?.trim() ?? '');
            if (stok == null || stok < 0) {
              return 'Stok harus berupa angka 0 atau lebih';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? prefixText,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      style: GoogleFonts.poppins(fontSize: 13),
      decoration: _inputDecoration(label, hint: hint, prefixText: prefixText),
      validator: validator,
    );
  }

  InputDecoration _inputDecoration(
    String label, {
    String? hint,
    String? prefixText,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefixText,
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
    );
  }
}
