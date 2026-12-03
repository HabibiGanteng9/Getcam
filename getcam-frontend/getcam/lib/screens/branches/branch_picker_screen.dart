import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../services/branch_service.dart';
import '../../widgets/common/app_state_views.dart';
import '../../widgets/customer/app_top_bar.dart';

/// Layar pemilihan cabang pengambilan.
///
/// Mengembalikan `true` lewat `Navigator.pop` bila cabang berhasil diganti.
class BranchPickerScreen extends StatefulWidget {
  final String? selectedBranchId;

  const BranchPickerScreen({super.key, this.selectedBranchId});

  @override
  State<BranchPickerScreen> createState() => _BranchPickerScreenState();
}

class _BranchPickerScreenState extends State<BranchPickerScreen> {
  final _branchService = BranchService();

  List<Map<String, dynamic>> _branches = [];
  bool _isLoading = true;
  String? _error;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.selectedBranchId;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final branches = await _branchService.getBranches();
      if (!mounted) return;
      setState(() {
        _branches = branches
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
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

  Future<void> _select(Map<String, dynamic> branch) async {
    final id = branch['id_branch']?.toString() ?? '';
    final name = branch['nama_cabang']?.toString() ?? 'Cabang';

    if (id.isEmpty) return;

    await _branchService.saveSelectedBranch(id, name);

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: const AppTopBar(title: 'Pilih Cabang'),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const AppSkeleton(height: 88, radius: 16),
      );
    }

    if (_error != null) {
      return AppErrorState(message: _error!, onRetry: _load);
    }

    if (_branches.isEmpty) {
      return AppEmptyState(
        icon: Icons.storefront_outlined,
        title: 'Belum ada cabang aktif',
        message: 'Saat ini belum ada cabang yang menerima penyewaan. '
            'Coba lagi nanti.',
        actionLabel: 'Muat Ulang',
        onAction: _load,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Barang diambil dan dikembalikan di cabang yang Anda pilih. '
          'Stok tiap cabang berbeda.',
          style: AppTheme.body,
        ),
        const SizedBox(height: 16),
        for (final branch in _branches) ...[
          _BranchCard(
            branch: branch,
            selected: _selectedId == branch['id_branch']?.toString(),
            onTap: () => _select(branch),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _BranchCard extends StatelessWidget {
  final Map<String, dynamic> branch;
  final bool selected;
  final VoidCallback onTap;

  const _BranchCard({
    required this.branch,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final name = branch['nama_cabang']?.toString() ?? 'Cabang';
    final address = branch['alamat']?.toString() ?? 'Alamat belum tersedia';
    final phone = branch['no_hp']?.toString();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? AppTheme.accentSoft : AppTheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            border: Border.all(
              color: selected ? AppTheme.accentStrong : AppTheme.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: selected
                      ? AppTheme.accentStrong
                      : AppTheme.canvas,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.storefront_rounded,
                  size: 20,
                  color: selected ? AppTheme.white : AppTheme.inkSoft,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTheme.titleCard),
                    const SizedBox(height: 2),
                    Text(
                      address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.caption,
                    ),
                    if (phone != null && phone.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(phone, style: AppTheme.caption),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 22,
                  color: AppTheme.accentStrong,
                )
              else
                Text(
                  'Pilih',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.accentStrong,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
