import 'package:flutter_test/flutter_test.dart';
import 'package:getcam/models/admin_product_model.dart';
import 'package:getcam/models/admin_rental_model.dart';
import 'package:getcam/models/admin_stats_model.dart';
import 'package:getcam/models/admin_user_model.dart';
import 'package:getcam/models/branch_model.dart';
import 'package:getcam/models/category_model.dart';
import 'package:getcam/models/rental_detail_model.dart';

void main() {
  group('CategoryModel.fromJson', () {
    test('memetakan field backend', () {
      final category = CategoryModel.fromJson({
        'id_category': 3,
        'nama_category': 'Stabilizer',
        'deskripsi': 'Perlengkapan pendukung',
      });

      expect(category.id, 3);
      expect(category.nama, 'Stabilizer');
      expect(category.deskripsi, 'Perlengkapan pendukung');
    });

    test('aman terhadap field hilang', () {
      final category = CategoryModel.fromJson({});
      expect(category.id, 0);
      expect(category.nama, '-');
    });
  });

  group('BranchModel', () {
    test('memetakan field backend', () {
      final branch = BranchModel.fromJson({
        'id_branch': 4,
        'nama_cabang': 'GetCam Tangerang',
        'alamat': 'Jl. Sudirman No. 10',
        'no_hp': '081234567890',
      });

      expect(branch.id, 4);
      expect(branch.nama, 'GetCam Tangerang');
      expect(branch.toUpdateBody()['status'], 'active');
    });
  });

  group('AdminProduct', () {
    Map<String, dynamic> row({
      required int id,
      required String nama,
      int stok = 2,
      int idStock = 1,
      String status = 'active',
    }) {
      return {
        'id_product': id,
        'nama_product': nama,
        'deskripsi': 'Deskripsi',
        'harga_sewa': '150000.00',
        'foto_product': null,
        'status': status,
        'id_category': 1,
        'nama_category': 'Kamera',
        'id_stock': idStock,
        'stok': stok,
      };
    }

    test('membaca baris produk cabang', () {
      final product = AdminProduct.fromBranchRow(
        row(id: 115, nama: 'Aputure 100d', stok: 3),
        branchId: 1,
        branchName: 'GetCam Depok',
      );

      expect(product.id, 115);
      expect(product.nama, 'Aputure 100d');
      expect(product.hargaSewa, 150000);
      expect(product.totalStok, 3);
      expect(product.jumlahCabang, 1);
      expect(product.aktif, isTrue);
    });

    test('menggabungkan stok dari beberapa cabang', () {
      final depok = AdminProduct.fromBranchRow(
        row(id: 115, nama: 'Aputure 100d', stok: 2, idStock: 1),
        branchId: 1,
        branchName: 'GetCam Depok',
      );

      final bogor = depok.mergeBranchRow(
        row(id: 115, nama: 'Aputure 100d', stok: 5, idStock: 2),
        branchId: 3,
        branchName: 'GetCam Bogor',
      );

      expect(bogor.totalStok, 7);
      expect(bogor.jumlahCabang, 2);
      expect(bogor.stocks[3]!.stok, 5);
      expect(bogor.stocks[3]!.branchName, 'GetCam Bogor');
    });

    test('produk nonaktif dikenali', () {
      final product = AdminProduct.fromBranchRow(
        row(id: 1, nama: 'Lama', status: 'inactive'),
        branchId: 1,
        branchName: 'GetCam Depok',
      );

      expect(product.aktif, isFalse);
    });

    test('daftarStok terurut berdasarkan nama cabang', () {
      var product = AdminProduct.fromBranchRow(
        row(id: 1, nama: 'X', stok: 1, idStock: 1),
        branchId: 2,
        branchName: 'GetCam Jakarta',
      );
      product = product.mergeBranchRow(
        row(id: 1, nama: 'X', stok: 1, idStock: 2),
        branchId: 1,
        branchName: 'GetCam Depok',
      );

      expect(product.daftarStok.first.branchName, 'GetCam Depok');
      expect(product.daftarStok.last.branchName, 'GetCam Jakarta');
    });
  });

  group('AdminRental', () {
    Map<String, dynamic> rentalJson({
      required String status,
      String? pengembalian,
      String selesai = '2026-12-01T17:00:00.000Z',
      String denda = '0.00',
    }) {
      return {
        'id_rental': 7,
        'username': 'Jaulbotak',
        'email': 'jaul@gmail.com',
        'nama_cabang': 'GetCam Depok',
        'tanggal_mulai': '2026-11-29T17:00:00.000Z',
        'tanggal_selesai': selesai,
        'tanggal_pengembalian': pengembalian,
        'total_harga': '750000.00',
        'denda': denda,
        'status': status,
        'created_at': '2026-11-30T13:30:12.000Z',
      };
    }

    test('memetakan data penyewaan', () {
      final rental = AdminRental.fromJson(rentalJson(status: 'paid'));

      expect(rental.id, 7);
      expect(rental.username, 'Jaulbotak');
      expect(rental.totalHarga, 750000);
      expect(rental.bisaDikembalikan, isTrue);
      expect(rental.jumlahHari, 3);
    });

    test('penyewaan selesai tidak bisa dikembalikan', () {
      final rental = AdminRental.fromJson(
        rentalJson(status: 'completed', pengembalian: '2026-12-02'),
      );

      expect(rental.bisaDikembalikan, isFalse);
      expect(rental.selesai, isTrue);
      expect(rental.hariTerlambat, 0);
    });

    test('penyewaan pending tidak bisa dikembalikan', () {
      final rental = AdminRental.fromJson(rentalJson(status: 'pending'));
      expect(rental.bisaDikembalikan, isFalse);
    });

    test('membaca denda dari backend', () {
      final rental = AdminRental.fromJson(
        rentalJson(status: 'completed', denda: '150000.00'),
      );

      expect(rental.denda, 150000);
    });
  });

  group('AdminStats', () {
    List<AdminProduct> products() {
      return [
        AdminProduct.fromBranchRow(
          {
            'id_product': 1,
            'nama_product': 'A',
            'harga_sewa': '100000',
            'status': 'active',
            'id_category': 1,
            'nama_category': 'Kamera',
            'id_stock': 1,
            'stok': 2,
          },
          branchId: 1,
          branchName: 'GetCam Depok',
        ),
        AdminProduct.fromBranchRow(
          {
            'id_product': 2,
            'nama_product': 'B',
            'harga_sewa': '200000',
            'status': 'inactive',
            'id_category': 1,
            'nama_category': 'Kamera',
            'id_stock': 2,
            'stok': 0,
          },
          branchId: 1,
          branchName: 'GetCam Depok',
        ),
      ];
    }

    List<AdminRental> rentals() {
      AdminRental build(int id, String status, double total, double denda,
          String createdAt) {
        return AdminRental(
          id: id,
          username: 'u$id',
          email: 'u$id@getcam.test',
          namaCabang: 'GetCam Depok',
          totalHarga: total,
          denda: denda,
          status: status,
          createdAt: createdAt,
        );
      }

      return [
        build(1, 'completed', 1000000, 50000, '2026-11-24T04:25:31.000Z'),
        build(2, 'paid', 500000, 0, '2026-11-30T13:28:45.000Z'),
        build(3, 'paid', 250000, 0, '2026-11-30T13:30:12.000Z'),
      ];
    }

    test('menghitung total dan status', () {
      final stats = AdminStats.from(
        products: products(),
        rentals: rentals(),
      );

      expect(stats.totalProduk, 2);
      expect(stats.totalProdukAktif, 1);
      expect(stats.totalTransaksi, 3);
      expect(stats.totalPendapatan, 1750000);
      expect(stats.totalDenda, 50000);
      expect(stats.statusCount('paid'), 2);
      expect(stats.statusCount('completed'), 1);
      expect(stats.statusCount('pending'), 0);
      expect(stats.rentalAktif, 2);
      expect(stats.rentalSelesai, 1);
    });

    test('transaksi terbaru terurut menurun', () {
      final stats = AdminStats.from(
        products: products(),
        rentals: rentals(),
      );

      expect(stats.rentalTerbaru.first.id, 3);
      expect(stats.rentalTerbaru.length, 3);
    });

    test('membatasi jumlah transaksi terbaru', () {
      final stats = AdminStats.from(
        products: products(),
        rentals: rentals(),
        recentLimit: 1,
      );

      expect(stats.rentalTerbaru.length, 1);
    });

    test('menghitung pengguna dan admin', () {
      final stats = AdminStats.from(
        products: products(),
        rentals: rentals(),
        users: const [
          AdminUser(
            id: 2,
            username: 'habibi',
            email: 'habibi@gmail.com',
            role: 'admin',
            totalRental: 0,
          ),
          AdminUser(
            id: 6,
            username: 'Jaulbotak',
            email: 'jaul@gmail.com',
            role: 'customer',
            totalRental: 2,
          ),
        ],
      );

      expect(stats.totalPengguna, 2);
      expect(stats.totalAdmin, 1);
    });

    test('pengguna default kosong bila tidak diberikan', () {
      final stats = AdminStats.from(
        products: products(),
        rentals: rentals(),
      );

      expect(stats.totalPengguna, 0);
      expect(stats.totalAdmin, 0);
    });
  });

  group('AdminProduct.fromAdminJson', () {
    test('memakai agregasi stok dari backend', () {
      final product = AdminProduct.fromAdminJson({
        'id_product': 115,
        'nama_product': 'Aputure Amaran 100d',
        'harga_sewa': '125000.00',
        'status': 'active',
        'id_category': 4,
        'nama_category': 'Lighting',
        'total_stok': 7,
        'jumlah_cabang': 2,
      });

      expect(product.id, 115);
      expect(product.nama, 'Aputure Amaran 100d');
      expect(product.totalStok, 7);
      expect(product.jumlahCabang, 2);
      expect(product.aktif, isTrue);
      expect(product.stocks, isEmpty);
    });

    test('produk tanpa stok tetap terbaca', () {
      final product = AdminProduct.fromAdminJson({
        'id_product': 139,
        'nama_product': 'Canon EOS R7',
        'harga_sewa': '400000.00',
        'status': 'inactive',
        'total_stok': 0,
        'jumlah_cabang': 0,
      });

      expect(product.totalStok, 0);
      expect(product.jumlahCabang, 0);
      expect(product.aktif, isFalse);
      expect(product.categoryName, 'Lainnya');
    });
  });

  group('AdminUser', () {
    test('memetakan field backend', () {
      final user = AdminUser.fromJson({
        'id_user': 6,
        'username': 'Jaulbotak',
        'email': 'jaul@gmail.com',
        'no_hp': '081200000006',
        'alamat': 'Jakarta',
        'role': 'customer',
        'created_at': '2026-11-20T03:00:00.000Z',
        'total_rental': 2,
      });

      expect(user.id, 6);
      expect(user.username, 'Jaulbotak');
      expect(user.isAdmin, isFalse);
      expect(user.totalRental, 2);
      expect(user.inisial, 'J');
    });

    test('aman terhadap field hilang', () {
      final user = AdminUser.fromJson({});

      expect(user.id, 0);
      expect(user.username, '-');
      expect(user.role, 'customer');
      expect(user.totalRental, 0);
    });

    test('ringkasan default nol bila data tidak ada', () {
      final summary = AdminUserSummary.fromJson(null);

      expect(summary.totalRental, 0);
      expect(summary.totalBelanja, 0);
      expect(summary.totalDenda, 0);
    });
  });

  group('AdminRentalDetail', () {
    test('menghitung total unit dan memetakan pembayaran', () {
      final detail = AdminRentalDetail.fromJson({
        'details': [
          {
            'id_detail': 5,
            'id_product': 115,
            'nama_product': 'Aputure Amaran 100d',
            'jumlah': 2,
            'harga_per_hari': '125000.00',
            'subtotal': '750000.00',
          },
          {
            'id_detail': 6,
            'id_product': 200,
            'nama_product': 'Sony A7 III',
            'jumlah': 1,
            'harga_per_hari': '350000.00',
            'subtotal': '350000.00',
          },
        ],
        'payment': {
          'id_payment': 3,
          'metode_pembayaran': 'transfer',
          'jumlah_bayar': '750000.00',
          'status': 'success',
          'tanggal_pembayaran': '2026-11-30T13:31:00.000Z',
        },
      });

      expect(detail.items, hasLength(2));
      expect(detail.totalUnit, 3);
      expect(detail.payment!.metode, 'transfer');
      expect(detail.payment!.lunas, isTrue);
      expect(detail.payment!.labelStatus, 'Lunas');
    });

    test('tanpa pembayaran menghasilkan null', () {
      final detail = AdminRentalDetail.fromJson({
        'details': [],
        'payment': null,
      });

      expect(detail.items, isEmpty);
      expect(detail.payment, isNull);
      expect(detail.totalUnit, 0);
    });

    test('label status pembayaran mengikuti enum backend', () {
      RentalPayment build(String status) => RentalPayment(
            id: 1,
            jumlahBayar: 0,
            status: status,
          );

      expect(build('success').labelStatus, 'Lunas');
      expect(build('pending').labelStatus, 'Menunggu Pembayaran');
      expect(build('failed').labelStatus, 'Gagal');
      expect(build('pending').lunas, isFalse);
    });
  });
}
