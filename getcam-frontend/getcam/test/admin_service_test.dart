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
    test('menggabungkan produk dari semua cabang', () async {
      final service = AdminService(
        client: MockClient((request) async {
          final path = request.url.path;

          if (path == '/api/branches') {
            return jsonResponse({
              'message': 'ok',
              'branches': [
                {
                  'id_branch': 1,
                  'nama_cabang': 'GetCam Depok',
                  'alamat': 'Jl. A',
                  'no_hp': '0811',
                },
                {
                  'id_branch': 3,
                  'nama_cabang': 'GetCam Bogor',
                  'alamat': 'Jl. B',
                  'no_hp': '0812',
                },
              ],
            });
          }

          if (path == '/api/branches/1/products') {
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
                  'id_stock': 69,
                  'stok': 2,
                },
              ],
            });
          }

          if (path == '/api/branches/3/products') {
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
                  'id_stock': 70,
                  'stok': 5,
                },
                {
                  'id_product': 200,
                  'nama_product': 'Sony A7 III',
                  'harga_sewa': '350000.00',
                  'status': 'inactive',
                  'id_category': 1,
                  'nama_category': 'Kamera',
                  'id_stock': 71,
                  'stok': 1,
                },
              ],
            });
          }

          fail('Endpoint tidak terduga: $path');
        }),
      );

      final products = await service.getAllProducts();

      expect(products, hasLength(2));

      final aputure = products.firstWhere((p) => p.id == 115);
      expect(aputure.totalStok, 7);
      expect(aputure.jumlahCabang, 2);

      final sony = products.firstWhere((p) => p.id == 200);
      expect(sony.aktif, isFalse);
    });

    test('tidak memanggil endpoint produk bila tidak ada cabang', () async {
      var branchProductsCalls = 0;

      final service = AdminService(
        client: MockClient((request) async {
          if (request.url.path == '/api/branches') {
            return jsonResponse({'message': 'ok', 'branches': []});
          }
          branchProductsCalls++;
          return jsonResponse({'message': 'ok', 'products': []});
        }),
      );

      expect(await service.getAllProducts(), isEmpty);
      expect(branchProductsCalls, 0);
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
    test('deactivateBranch memakai DELETE', () async {
      final service = AdminService(
        client: MockClient((request) async {
          expect(request.method, 'DELETE');
          expect(request.url.path, '/api/branches/2');

          return jsonResponse({'message': 'Cabang berhasil dinonaktifkan'});
        }),
      );

      await service.deactivateBranch(2);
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
