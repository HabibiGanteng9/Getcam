import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/theme.dart';
import '../../../models/admin_product_model.dart';
import '../../../models/branch_model.dart';
import '../../../services/admin_service.dart';
import '../../../services/image_url.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/admin/admin_confirm_dialog.dart';
import '../../../widgets/admin/admin_page_header.dart';
import '../../../widgets/admin/admin_search_field.dart';
import '../../../widgets/admin/admin_state_view.dart';
import '../../../widgets/admin/status_badge.dart';

/// Pengelolaan stok satu cabang.
///
/// Menggunakan `GET /branches/:id/products` untuk daftar produk cabang,
/// `PUT /stocks/:id_stock` untuk mengubah jumlah, `POST /branches/:id/products`
/// untuk menambah produk baru ke cabang, dan `DELETE /stocks/:id_stock`
/// untuk melepas produk dari cabang.
class AdminBranchStockScreen extends StatefulWidget {
  final BranchModel branch;

  const AdminBranchStockScreen({
    super.key,
    required this.branch,
  });

  @override
  State<AdminBranchStockScreen> createState() => _AdminBranchStockScreenState();
}

class _AdminBranchStockScreenState extends State<AdminBranchStockScreen> {
  final AdminService _service = AdminService();

  /// Baris produk cabang apa adanya dari API (butuh `id_stock`).
  List<Map<String, dynamic>> _rows = [];
  bool _isLoading = true;
  String? _error;
  String _search = '';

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
      final rows = await _service.getBranchProducts(widget.branch.id);

      if (!mounted) return;

      setState(() {
        _rows = rows;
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

  List<Map<String, dynamic>> get _filtered {
    final keyword = _search.trim().toLowerCase();
    if (keyword.isEmpty) return _rows;

    return _rows.where((row) {
      final nama = row['nama_product']?.toString().toLowerCase() ?? '';
      final kategori = row['nama_category']?.toString().toLowerCase() ?? '';
      return nama.contains(keyword) || kategori.contains(keyword);
    }).toList();
  }

  int get _totalUnit => _rows.fold(
        0,
        (total, row) => total + (int.tryParse('${row['stok']}') ?? 0),
      );

  Future<void> _editStock(Map<String, dynamic> row) async {
    final controller = TextEditingController(
      text: '${int.tryParse('${row['stok']}') ?? 0}',
    );

    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        ),
        title: Text(
          'Ubah Stok',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              row['nama_product']?.toString() ?? '-',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppTheme.greyDark,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: GoogleFonts.poppins(fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Jumlah stok',
                filled: true,
                fillColor: AppTheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              Navigator.pop(dialogContext, parsed);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (value == null || !mounted) return;

    if (value < 0) {
      _showMessage('Stok tidak boleh negatif');
      return;
    }

    try {
      await _service.updateStock(
        idStock: int.tryParse('${row['id_stock']}') ?? 0,
        stok: value,
      );

      if (!mounted) return;
      _showMessage('Stok berhasil diperbarui');
      await _load();
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _removeFromBranch(Map<String, dynamic> row) async {
    final confirmed = await AdminConfirmDialog.show(
      context,
      title: 'Hapus dari Cabang?',
      message:
          '"${row['nama_product']}" akan dilepas dari ${widget.branch.nama} '
          'sehingga tidak dapat disewa di cabang ini.',
      confirmLabel: 'Hapus',
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    try {
      await _service.deleteStock(int.tryParse('${row['id_stock']}') ?? 0);

      if (!mounted) return;
      _showMessage('Produk dilepas dari cabang');
      await _load();
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _addProduct() async {
    setState(() => _isLoading = true);

    List<AdminProduct> semua;

    try {
      semua = await _service.getAllProducts();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
      return;
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    final sudahAda = _rows
        .map((row) => int.tryParse('${row['id_product']}') ?? 0)
        .toSet();

    final tersedia = semua.where((p) => !sudahAda.contains(p.id)).toList();

    if (tersedia.isEmpty) {
      _showMessage('Semua produk sudah tersedia di cabang ini');
      return;
    }

    final hasil = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddProductSheet(
        products: tersedia,
        branchName: widget.branch.nama,
      ),
    );

    if (hasil == null || !mounted) return;

    try {
      await _service.addProductToBranch(
        branchId: widget.branch.id,
        productId: hasil['product_id'] as int,
        stok: hasil['stok'] as int,
      );

      if (!mounted) return;
      _showMessage('Produk berhasil ditambahkan ke cabang');
      await _load();
    } catch (e) {
      if (!mounted) return;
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
          widget.branch.nama,
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppTheme.primary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Tambah produk ke cabang',
            onPressed: _isLoading ? null : _addProduct,
            icon: const Icon(Icons.add_box_outlined),
          ),
        ],
      ),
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

    return RefreshIndicator(
      color: AppTheme.accentStrong,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          AdminPageHeader(
            title: 'Stok Produk',
            subtitle: '${_rows.length} produk · $_totalUnit unit',
          ),
          const SizedBox(height: 16),
          AdminSearchField(
            hint: 'Cari produk di cabang ini',
            value: _search,
            onChanged: (value) => setState(() => _search = value),
          ),
          const SizedBox(height: 16),
          if (_rows.isEmpty)
            _buildEmpty()
          else if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'Tidak ada produk yang cocok.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppTheme.greyDark,
                ),
              ),
            )
          else
            ...filtered.map(_buildStockCard),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.warehouse_outlined,
            size: 40,
            color: AppTheme.accentStrong,
          ),
          const SizedBox(height: 12),
          Text(
            'Cabang ini belum punya produk',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tambahkan produk agar dapat disewa di cabang ini.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppTheme.greyDark,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _addProduct,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Tambah Produk'),
          ),
        ],
      ),
    );
  }

  Widget _buildStockCard(Map<String, dynamic> row) {
    final nama = row['nama_product']?.toString() ?? '-';
    final kategori = row['nama_category']?.toString() ?? '-';
    final stok = int.tryParse('${row['stok']}') ?? 0;
    final harga = row['harga_sewa'];
    final status = row['status']?.toString() ?? 'active';
    final foto = resolveImageUrl(row['foto_product']?.toString());

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Container(
              width: 48,
              height: 48,
              color: AppTheme.accentSoft,
              child: foto != null && foto.isNotEmpty
                  ? Image.network(
                      foto,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.camera_alt_outlined,
                        size: 20,
                        color: AppTheme.accentStrong,
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt_outlined,
                      size: 20,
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
                  nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$kategori · ${Formatters.rupiah(harga)}/hari',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    color: AppTheme.greyDark,
                  ),
                ),
                const SizedBox(height: 5),
                StatusBadge.aktif(status),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              Text(
                '$stok',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: stok == 0 ? AppTheme.errorRed : AppTheme.primary,
                ),
              ),
              Text(
                'unit',
                style: GoogleFonts.poppins(
                  fontSize: 9,
                  color: AppTheme.grey,
                ),
              ),
            ],
          ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert_rounded,
              size: 18,
              color: AppTheme.greyDark,
            ),
            onSelected: (value) {
              if (value == 'edit') _editStock(row);
              if (value == 'remove') _removeFromBranch(row);
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    const Icon(Icons.edit_outlined, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      'Ubah stok',
                      style: GoogleFonts.poppins(fontSize: 12),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'remove',
                child: Row(
                  children: [
                    const Icon(
                      Icons.delete_outline_rounded,
                      size: 16,
                      color: AppTheme.errorRed,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Hapus dari cabang',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppTheme.errorRed,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet untuk memilih produk yang belum ada di cabang.
class _AddProductSheet extends StatefulWidget {
  final List<AdminProduct> products;
  final String branchName;

  const _AddProductSheet({
    required this.products,
    required this.branchName,
  });

  @override
  State<_AddProductSheet> createState() => _AddProductSheetState();
}

class _AddProductSheetState extends State<_AddProductSheet> {
  String _search = '';
  AdminProduct? _selected;
  final _stokController = TextEditingController(text: '1');

  @override
  void dispose() {
    _stokController.dispose();
    super.dispose();
  }

  List<AdminProduct> get _filtered {
    final keyword = _search.trim().toLowerCase();
    if (keyword.isEmpty) return widget.products;

    return widget.products
        .where((p) => p.nama.toLowerCase().contains(keyword))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;

    return Container(
      height: height * 0.82,
      decoration: const BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.grey,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tambah Produk ke ${widget.branchName}',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hanya produk yang sudah punya stok di cabang lain. Untuk '
                  'produk baru, buat lewat menu Produk.',
                  style: GoogleFonts.poppins(
                    fontSize: 9.5,
                    height: 1.4,
                    color: AppTheme.greyDark,
                  ),
                ),
                const SizedBox(height: 10),
                AdminSearchField(
                  hint: 'Cari produk',
                  value: _search,
                  onChanged: (value) => setState(() => _search = value),
                ),
              ],
            ),
          ),
          Expanded(
            child: _filtered.isEmpty
                ? Center(
                    child: Text(
                      'Produk tidak ditemukan',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppTheme.greyDark,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: _filtered.length,
                    itemBuilder: (context, index) {
                      final product = _filtered[index];
                      final selected = _selected?.id == product.id;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                          border: Border.all(
                            color: selected
                                ? AppTheme.accentStrong
                                : AppTheme.line,
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                          ),
                          title: Text(
                            product.nama,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            '${product.categoryName} · '
                            '${Formatters.rupiah(product.hargaSewa)}/hari',
                            style: GoogleFonts.poppins(fontSize: 9),
                          ),
                          trailing: Icon(
                            selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            size: 18,
                            color: selected
                                ? AppTheme.accentStrong
                                : AppTheme.grey,
                          ),
                          onTap: () => setState(() => _selected = product),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      'Stok awal',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppTheme.greyDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 90,
                      height: 42,
                      child: TextField(
                        controller: _stokController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontSize: 13),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppTheme.surface,
                          contentPadding: EdgeInsets.zero,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          onPressed: _selected == null
                              ? null
                              : () {
                                  final stok = int.tryParse(
                                        _stokController.text.trim(),
                                      ) ??
                                      0;

                                  Navigator.pop(context, {
                                    'product_id': _selected!.id,
                                    'stok': stok < 0 ? 0 : stok,
                                  });
                                },
                          child: Text(
                            'Tambahkan',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
