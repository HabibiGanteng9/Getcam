import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:getcam/services/admin_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'auth_token': 'token-uji'});
  });

  http.Response jsonResponse(Object body, {int status = 200}) {
    return http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );
  }

  group('AdminService.getCategories', () {
    test('mengirim token dan memetakan hasil', () async {
      String? authHeader;

      final service = AdminService(
        client: MockClient((request) async {
          authHeader = request.headers['Authorization'];
          expect(request.url.path, '/api/categories');

          return jsonResponse({
            'message': 'ok',
            'categories': [
              {'id_category': 1, 'nama_category': 'Kamera', 'deskripsi': null},
              {'id_category': 2, 'nama_category': 'Lighting', 'deskripsi': 'Lampu'},
            ],
          });
        }),
      );

      final categories = await service.getCategories();

      expect(authHeader, 'Bearer token-uji');
      expect(categories, hasLength(2));
      expect(categories.first.nama, 'Kamera');
    });

    test('mengembalikan list kosong bila field hilang', () async {
      final service = AdminService(
        client: MockClient((_) async => jsonResponse({'message': 'ok'})),
      );

      expect(await service.getCategories(), isEmpty);
    });

    test('menerjemahkan pesan 401', () async {
      final service = AdminService(
        client: MockClient(
          (_) async => jsonResponse({'message': 'Unauthorized'}, status: 401),
        ),
      );

      await expectLater(
        service.getCategories(),
        throwsA(
          isA<AdminApiException>().having(
            (e) => e.message,
            'message',
            contains('login kembali'),
          ),
        ),
      );
    });

    test('menerjemahkan pesan 403', () async {
      final service = AdminService(
        client: MockClient(
          (_) async => jsonResponse({'message': 'Forbidden'}, status: 403),
        ),
      );

      await expectLater(
        service.getCategories(),
        throwsA(
          isA<AdminApiException>().having(
            (e) => e.message,
            'message',
            contains('khusus admin'),
          ),
        ),
      );
    });

    test('memakai message dari backend untuk error lain', () async {
      final service = AdminService(
        client: MockClient(
          (_) async => jsonResponse(
            {'message': 'Terjadi kesalahan pada server'},
            status: 500,
          ),
        ),
      );

      await expectLater(
        service.getCategories(),
        throwsA(
          isA<AdminApiException>().having(
            (e) => e.message,
            'message',
            'Terjadi kesalahan pada server',
          ),
        ),
      );
    });

    test('memberi pesan cadangan bila body bukan JSON', () async {
      final service = AdminService(
        client: MockClient(
          (_) async => http.Response('<html>Bad Gateway</html>', 502),
        ),
      );

      await expectLater(
        service.getCategories(),
        throwsA(
          isA<AdminApiException>().having(
            (e) => e.message,
            'message',
            contains('Gagal memuat kategori'),
          ),
        ),
      );
    });
  });

  group('AdminService.getAllProducts', () {
    test('memakai satu request ke /api/products/admin/all', () async {
      final calls = <String>[];

      final service = AdminService(
        client: MockClient((request) async {
          calls.add(request.url.path);

          expect(request.url.path, '/api/products/admin/all');

          return jsonResponse({
            'message': 'ok',
            'products': [
              {
                'id_product': 115,
                'nama_product': 'Aputure 100d',
                'harga_sewa': '125000.00',
                'status': 'active',
                'id_category': 4,
                'nama_category': 'Lighting',
                'total_stok': 7,
                'jumlah_cabang': 2,
              },
              {
                'id_product': 139,
                'nama_product': 'Canon EOS R7',
                'harga_sewa': '400000.00',
                'status': 'inactive',
                'id_category': 1,
                'nama_category': 'Kamera',
                'total_stok': 0,
                'jumlah_cabang': 0,
              },
            ],
          });
        }),
      );

      final products = await service.getAllProducts();

      expect(calls, ['/api/products/admin/all']);
      expect(products, hasLength(2));

      final aputure = products.firstWhere((p) => p.id == 115);
      expect(aputure.totalStok, 7);
      expect(aputure.jumlahCabang, 2);
      expect(aputure.aktif, isTrue);

      final canon = products.firstWhere((p) => p.id == 139);
      expect(canon.totalStok, 0);
      expect(canon.jumlahCabang, 0);
      expect(canon.aktif, isFalse);
    });

    test('mengembalikan daftar kosong tanpa error', () async {
      final service = AdminService(
        client: MockClient((request) async {
          return jsonResponse({'message': 'ok', 'products': []});
        }),
      );

      expect(await service.getAllProducts(), isEmpty);
    });
  });

  group('AdminService.getAllBranches', () {
    test('memakai endpoint admin dan memetakan status', () async {
      final service = AdminService(
        client: MockClient((request) async {
          expect(request.url.path, '/api/branches/admin/all');

          return jsonResponse({
            'message': 'ok',
            'branches': [
              {
                'id_branch': 1,
                'nama_cabang': 'GetCam Depok',
                'alamat': 'Jl. A',
                'no_hp': '0811',
                'status': 'active',
              },
              {
                'id_branch': 9,
                'nama_cabang': 'GetCam Lama',
                'alamat': 'Jl. Lama',
                'no_hp': '0819',
                'status': 'inactive',
              },
            ],
          });
        }),
      );

      final branches = await service.getAllBranches();

      expect(branches, hasLength(2));
      expect(branches.first.aktif, isTrue);
      expect(branches.last.aktif, isFalse);
      expect(branches.last.status, 'inactive');
    });
  });

  group('AdminService CRUD kategori', () {
    test('createCategory mengirim nama dan deskripsi', () async {
      late Map<String, dynamic> body;

      final service = AdminService(
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/categories');
          body = jsonDecode(request.body) as Map<String, dynamic>;

          return jsonResponse({
            'message': 'ok',
            'category': {'id_category': 11, 'nama_category': 'Tripod'},
          }, status: 201);
        }),
      );

      await service.createCategory(nama: 'Tripod', deskripsi: 'Kaki tiga');

      expect(body['nama_category'], 'Tripod');
      expect(body['deskripsi'], 'Kaki tiga');
    });

    test('createCategory meneruskan pesan 409 dari backend', () async {
      final service = AdminService(
        client: MockClient((request) async {
          return jsonResponse(
            {'message': 'Kategori sudah ada'},
            status: 409,
          );
        }),
      );

      expect(
        () => service.createCategory(nama: 'Kamera'),
        throwsA(
          predicate(
            (e) => e.toString().contains('Kategori sudah ada'),
          ),
        ),
      );
    });

    test('deleteCategory memanggil DELETE dengan id', () async {
      final service = AdminService(
        client: MockClient((request) async {
          expect(request.method, 'DELETE');
          expect(request.url.path, '/api/categories/7');

          return jsonResponse({'message': 'ok'});
        }),
      );

      await service.deleteCategory(7);
    });

    test('deleteCategory meneruskan pesan 409 saat kategori dipakai', () async {
      final service = AdminService(
        client: MockClient((request) async {
          return jsonResponse(
            {'message': 'Kategori masih dipakai oleh 2 produk'},
            status: 409,
          );
        }),
      );

      expect(
        () => service.deleteCategory(1),
        throwsA(
          predicate(
            (e) => e.toString().contains('masih dipakai'),
          ),
        ),
      );
    });
  });

  group('AdminService pengguna', () {
    test('getUsers memetakan daftar akun', () async {
      final service = AdminService(
        client: MockClient((request) async {
          expect(request.url.path, '/api/users');

          return jsonResponse({
            'message': 'ok',
            'users': [
              {
                'id_user': 2,
                'username': 'habibi',
                'email': 'habibi@gmail.com',
                'role': 'admin',
                'total_rental': 0,
              },
              {
                'id_user': 6,
                'username': 'Jaulbotak',
                'email': 'jaul@gmail.com',
                'role': 'customer',
                'total_rental': 2,
              },
            ],
          });
        }),
      );

      final users = await service.getUsers();

      expect(users, hasLength(2));
      expect(users.first.isAdmin, isTrue);
      expect(users.last.isAdmin, isFalse);
      expect(users.last.totalRental, 2);
    });

    test('getUserDetail memetakan ringkasan penyewaan', () async {
      final service = AdminService(
        client: MockClient((request) async {
          expect(request.url.path, '/api/users/6');

          return jsonResponse({
            'message': 'ok',
            'user': {
              'id_user': 6,
              'username': 'Jaulbotak',
              'email': 'jaul@gmail.com',
              'role': 'customer',
            },
            'ringkasan': {
              'total_rental': 2,
              'total_belanja': '850000.00',
              'total_denda': '50000.00',
              'rental_aktif': 1,
              'rental_selesai': 1,
            },
          });
        }),
      );

      final detail = await service.getUserDetail(6);

      expect(detail.user.username, 'Jaulbotak');
      expect(detail.ringkasan.totalRental, 2);
      expect(detail.ringkasan.totalBelanja, 850000);
      expect(detail.ringkasan.totalDenda, 50000);
    });

    test('updateUserRole mengirim role baru', () async {
      late Map<String, dynamic> body;

      final service = AdminService(
        client: MockClient((request) async {
          expect(request.method, 'PUT');
          expect(request.url.path, '/api/users/6/role');
          body = jsonDecode(request.body) as Map<String, dynamic>;

          return jsonResponse({'message': 'ok'});
        }),
      );

      await service.updateUserRole(id: 6, role: 'admin');

      expect(body['role'], 'admin');
    });
  });

  group('AdminService.getRentalDetail', () {
    test('memetakan rincian barang dan pembayaran', () async {
      final service = AdminService(
        client: MockClient((request) async {
          expect(request.url.path, '/api/rentals/admin/3');

          return jsonResponse({
            'message': 'ok',
            'rental': {
              'id_rental': 3,
              'username': 'Jaulbotak',
              'nama_cabang': 'GetCam Depok',
              'status': 'paid',
            },
            'details': [
              {
                'id_detail': 5,
                'id_product': 115,
                'nama_product': 'Aputure Amaran 100d',
                'jumlah': 2,
                'harga_per_hari': '125000.00',
                'subtotal': '750000.00',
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
        }),
      );

      final detail = await service.getRentalDetail(3);

      expect(detail.items, hasLength(1));
      expect(detail.items.first.namaProduct, 'Aputure Amaran 100d');
      expect(detail.items.first.subtotal, 750000);
      expect(detail.totalUnit, 2);
      expect(detail.payment, isNotNull);
      expect(detail.payment!.metode, 'transfer');
      expect(detail.payment!.status, 'success');
    });

    test('mendukung penyewaan tanpa pembayaran', () async {
      final service = AdminService(
        client: MockClient((request) async {
          return jsonResponse({
            'message': 'ok',
            'rental': {'id_rental': 9, 'status': 'pending'},
            'details': [],
            'payment': null,
          });
        }),
      );

      final detail = await service.getRentalDetail(9);

      expect(detail.items, isEmpty);
      expect(detail.payment, isNull);
    });
  });

  group('AdminService.createProduct', () {
    test('mengirim body yang benar dan mengembalikan id baru', () async {
      late Map<String, dynamic> sentBody;

      final service = AdminService(
        client: MockClient((request) async {
          sentBody = jsonDecode(request.body) as Map<String, dynamic>;

          return jsonResponse(
            {'message': 'Produk berhasil ditambahkan', 'id_product': 210},
            status: 201,
          );
        }),
      );

      final id = await service.createProduct(
        categoryId: 4,
        nama: 'Aputure 300d',
        deskripsi: 'Lampu',
        hargaSewa: 200000,
      );

      expect(id, 210);
      expect(sentBody['category_id'], 4);
      expect(sentBody['nama_product'], 'Aputure 300d');
      expect(sentBody['harga_sewa'], 200000);
    });

    test('menolak respons tanpa id', () async {
      final service = AdminService(
        client: MockClient(
          (_) async => jsonResponse({'message': 'ok'}, status: 201),
        ),
      );

      final id = await service.createProduct(
        categoryId: 1,
        nama: 'X',
        hargaSewa: 1000,
      );

      expect(id, 0);
    });
  });

  group('AdminService.updateProduct', () {
    test('selalu mengirim foto lama agar tidak terhapus', () async {
      late Map<String, dynamic> sentBody;

      final service = AdminService(
        client: MockClient((request) async {
          sentBody = jsonDecode(request.body) as Map<String, dynamic>;
          return jsonResponse({'message': 'Produk berhasil diperbarui'});
        }),
      );

      await service.updateProduct(
        id: 115,
        categoryId: 4,
        nama: 'Aputure 100d',
        hargaSewa: 125000,
        fotoProduct: 'https://cdn.getcam.test/a.jpg',
        status: 'inactive',
      );

      expect(sentBody['foto_product'], 'https://cdn.getcam.test/a.jpg');
      expect(sentBody['status'], 'inactive');
    });
  });

  group('AdminService.getStocks', () {
    test('mengirim query branch_id', () async {
      final service = AdminService(
        client: MockClient((request) async {
          expect(request.url.queryParameters['branch_id'], '1');

          return jsonResponse({
            'message': 'ok',
            'stocks': [
              {
                'id_stock': 69,
                'id_branch': 1,
                'nama_cabang': 'GetCam Depok',
                'id_product': 115,
                'nama_product': 'Aputure 100d',
                'stok': 2,
              },
            ],
          });
        }),
      );

      final stocks = await service.getStocks(branchId: 1);

      expect(stocks, hasLength(1));
      expect(stocks.first.idStock, 69);
      expect(stocks.first.stok, 2);
    });
  });

  group('AdminService.getAllRentals', () {
    test('memetakan data penyewaan', () async {
      final service = AdminService(
        client: MockClient((request) async {
          expect(request.url.path, '/api/rentals/admin/all');

          return jsonResponse({
            'message': 'ok',
            'rentals': [
              {
                'id_rental': 3,
                'username': 'Jaulbotak',
                'email': 'jaul@gmail.com',
                'nama_cabang': 'GetCam Depok',
                'tanggal_mulai': '2026-11-29T17:00:00.000Z',
                'tanggal_selesai': '2026-12-01T17:00:00.000Z',
                'tanggal_pengembalian': null,
                'total_harga': '750000.00',
                'denda': '0.00',
                'status': 'paid',
                'created_at': '2026-11-30T13:30:12.000Z',
              },
            ],
          });
        }),
      );

      final rentals = await service.getAllRentals();

      expect(rentals, hasLength(1));
      expect(rentals.first.id, 3);
      expect(rentals.first.totalHarga, 750000);
      expect(rentals.first.bisaDikembalikan, isTrue);
    });
  });

  group('AdminService.returnRental', () {
    test('mengembalikan objek rental dari respons', () async {
      final service = AdminService(
        client: MockClient((request) async {
          expect(request.method, 'PUT');
          expect(request.url.path, '/api/rentals/3/return');

          return jsonResponse({
            'message': 'Barang berhasil dikembalikan',
            'rental': {
              'tanggal_pengembalian': '2026-12-02T17:00:00.000Z',
              'total_barang': 2,
              'hari_terlambat': 1,
              'denda_per_barang': 50000,
              'total_denda': 100000,
              'status': 'completed',
            },
          });
        }),
      );

      final result = await service.returnRental(3);

      expect(result['total_denda'], 100000);
      expect(result['hari_terlambat'], 1);
    });

    test('melempar pesan backend bila status tidak valid', () async {
      final service = AdminService(
        client: MockClient(
          (_) async => jsonResponse(
            {'message': 'Penyewaan tidak dapat dikembalikan'},
            status: 400,
          ),
        ),
      );

      await expectLater(
        service.returnRental(9),
        throwsA(
          isA<AdminApiException>().having(
            (e) => e.message,
            'message',
            'Penyewaan tidak dapat dikembalikan',
          ),
        ),
      );
    });
  });

  group('AdminService branch & stock', () {
    test('updateBranch mengirim status yang diminta', () async {
      late Map<String, dynamic> sentBody;

      final service = AdminService(
        client: MockClient((request) async {
          expect(request.method, 'PUT');
          expect(request.url.path, '/api/branches/9');
          sentBody = jsonDecode(request.body) as Map<String, dynamic>;

          return jsonResponse({'message': 'Cabang berhasil diperbarui'});
        }),
      );

      await service.updateBranch(
        id: 9,
        nama: 'GetCam Lama',
        alamat: 'Jl. Lama No. 9',
        noHp: '0811000009',
        status: 'active',
      );

      expect(sentBody['status'], 'active');
      expect(sentBody['nama_cabang'], 'GetCam Lama');
    });

    test('updateStock mengirim jumlah baru', () async {
      late Map<String, dynamic> sentBody;

      final service = AdminService(
        client: MockClient((request) async {
          expect(request.url.path, '/api/stocks/69');
          sentBody = jsonDecode(request.body) as Map<String, dynamic>;

          return jsonResponse({'message': 'Stok berhasil diperbarui'});
        }),
      );

      await service.updateStock(idStock: 69, stok: 8);

      expect(sentBody['stok'], 8);
    });

    test('addProductToBranch mengirim product_id dan stok', () async {
      late Map<String, dynamic> sentBody;

      final service = AdminService(
        client: MockClient((request) async {
          expect(request.url.path, '/api/branches/4/products');
          sentBody = jsonDecode(request.body) as Map<String, dynamic>;

          return jsonResponse({'message': 'Produk ditambahkan'}, status: 201);
        }),
      );

      await service.addProductToBranch(branchId: 4, productId: 115, stok: 3);

      expect(sentBody['product_id'], 115);
      expect(sentBody['stok'], 3);
    });
  });
}
