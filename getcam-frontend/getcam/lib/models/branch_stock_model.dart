/// Satu baris `product_stocks` untuk sebuah cabang.
class BranchStock {
  final int idStock;
  final int branchId;
  final String branchName;
  final int stok;

  const BranchStock({
    required this.idStock,
    required this.branchId,
    required this.branchName,
    required this.stok,
  });
}
