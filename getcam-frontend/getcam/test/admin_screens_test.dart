import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:getcam/config/theme.dart';
import 'package:getcam/models/branch_model.dart';
import 'package:getcam/models/category_model.dart';
import 'package:getcam/models/user_model.dart';
import 'package:getcam/screens/admin/admin_shell.dart';
import 'package:getcam/screens/admin/branches/admin_branch_screen.dart';
import 'package:getcam/screens/admin/categories/admin_category_screen.dart';
import 'package:getcam/screens/admin/dashboard/admin_dashboard_screen.dart';
import 'package:getcam/screens/admin/fines/admin_fine_screen.dart';
import 'package:getcam/screens/admin/products/admin_product_form_screen.dart';
import 'package:getcam/screens/admin/products/admin_product_list_screen.dart';
import 'package:getcam/screens/admin/rentals/admin_rental_list_screen.dart';
import 'package:getcam/screens/admin/rentals/admin_rental_detail_screen.dart';
import 'package:getcam/screens/admin/users/admin_user_screen.dart';
import 'package:getcam/services/admin_service.dart';
import 'package:getcam/widgets/admin/admin_search_field.dart';
import 'package:getcam/widgets/admin/status_badge.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Backend tiruan yang meniru kontrak API asli untuk data uji kecil.
class FakeBackend {
  int returnCalls = 0;
  final List<String> calls = [];

  /// Body `PUT /api/branches/:id` yang diterima, untuk memeriksa status.
  final List<Map<String, dynamic>> branchUpdates = [];

  static final List<Map<String, dynamic>> _branches = [
    {
      'id_branch': 1,
      'nama_cabang': 'GetCam Depok',
      'alamat': 'Jl. Margonda No. 1',
      'no_hp': '0811000001',
    },
    {
      'id_branch': 3,
      'nama_cabang': 'GetCam Bogor',
      'alamat': 'Jl. Pajajaran No. 2',
      'no_hp': '0811000002',
    },
  ];

  static Map<String, dynamic> _branchProduct({
    required int productId,
    required String nama,
    required int categoryId,
    required String categoryName,
    required int stockId,
    required int stok,
    String status = 'active',
    String harga = '125000.00',
  }) {
    return {
      'id_product': productId,
      'nama_product': nama,
      'deskripsi': 'Deskripsi $nama',
      'harga_sewa': harga,
      'foto_product': null,
      'status': status,
      'id_category': categoryId,
      'nama_category': categoryName,
      'id_stock': stockId,
      'stok': stok,
    };
  }

  /// Baris `GET /api/products/admin/all` (sudah teragregasi backend).
  static Map<String, dynamic> _adminProduct({
    required int productId,
    required String nama,
    required int categoryId,
    required String categoryName,
    required int totalStok,
    required int jumlahCabang,
    String status = 'active',
    String harga = '125000.00',
  }) {
    return {
      'id_product': productId,
      'nama_product': nama,
      'deskripsi': 'Deskripsi $nama',
      'harga_sewa': harga,
      'foto_product': null,
      'status': status,
      'id_category': categoryId,
      'nama_category': categoryName,
      'total_stok': totalStok,
      'jumlah_cabang': jumlahCabang,
    };
  }

  static final List<Map<String, dynamic>> _users = [
    {
      'id_user': 2,
      'username': 'habibi',
      'email': 'habibi@gmail.com',
      'no_hp': '081200000002',
      'alamat': 'Depok',
      'role': 'admin',
      'created_at': '2026-11-01T03:00:00.000Z',
      'total_rental': 0,
    },
    {
      'id_user': 6,
      'username': 'Jaulbotak',
      'email': 'jaul@gmail.com',
      'no_hp': '081200000006',
      'alamat': 'Jakarta',
      'role': 'customer',
      'created_at': '2026-11-20T03:00:00.000Z',
      'total_rental': 2,
    },
  ];

  /// Endpoint tulis kategori: menyimpan perubahan di memori uji.
  final List<Map<String, dynamic>> categories = [
    {'id_category': 1, 'nama_category': 'Kamera', 'deskripsi': 'Kamera mirrorless'},
    {'id_category': 4, 'nama_category': 'Lighting', 'deskripsi': 'Lampu studio'},
  ];

  http.Response _json(Object body, {int status = 200}) {
    return http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );
  }

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path;
    calls.add('${request.method} $path');

    if (request.method == 'POST' && path == '/api/categories') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final nama = (body['nama_category'] as String).trim();

      if (categories.any(
        (c) => (c['nama_category'] as String).toLowerCase() ==
            nama.toLowerCase(),
      )) {
        return _json({'message': 'Kategori sudah ada'}, status: 409);
      }

      final created = {
        'id_category': 99,
        'nama_category': nama,
        'deskripsi': body['deskripsi'],
      };
      categories.add(created);

      return _json(
        {'message': 'ok', 'category': created},
        status: 201,
      );
    }

    if (request.method == 'PUT' && path.startsWith('/api/categories/')) {
      final id = int.parse(path.split('/').last);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final index = categories.indexWhere((c) => c['id_category'] == id);

      if (index < 0) {
        return _json({'message': 'Kategori tidak ditemukan'}, status: 404);
      }

      categories[index] = {
        ...categories[index],
        'nama_category': body['nama_category'],
        'deskripsi': body['deskripsi'],
      };

      return _json({'message': 'ok'});
    }

    if (request.method == 'DELETE' && path.startsWith('/api/categories/')) {
      final id = int.parse(path.split('/').last);

      // Kategori 1 dipakai produk -> backend menolak.
      if (id == 1) {
        return _json(
          {'message': 'Kategori masih dipakai oleh 1 produk'},
          status: 409,
        );
      }

      categories.removeWhere((c) => c['id_category'] == id);
      return _json({'message': 'ok'});
    }

    if (request.method == 'PUT' && path.startsWith('/api/users/')) {
      final id = int.parse(path.split('/')[3]);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final index = _users.indexWhere((u) => u['id_user'] == id);

      if (index < 0) {
        return _json({'message': 'Pengguna tidak ditemukan'}, status: 404);
      }

      if (id == 2) {
        return _json(
          {'message': 'Anda tidak dapat mengubah role akun sendiri'},
          status: 400,
        );
      }

      _users[index] = {..._users[index], 'role': body['role']};
      return _json({'message': 'ok'});
    }

    if (request.method == 'PUT' && path.startsWith('/api/branches/')) {
      branchUpdates.add(jsonDecode(request.body) as Map<String, dynamic>);
      return _json({'message': 'Cabang berhasil diperbarui'});
    }

    switch (path) {
      case '/api/branches':
        return _json({'message': 'ok', 'branches': _branches});

      case '/api/branches/admin/all':
        return _json({
          'message': 'ok',
          'branches': [
            ..._branches,
            {
              'id_branch': 9,
              'nama_cabang': 'GetCam Lama',
              'alamat': 'Jl. Lama No. 9',
              'no_hp': '0811000009',
              'status': 'inactive',
            },
          ].map((branch) => {
                'status': 'active',
                ...branch,
              }).toList(),
        });

      case '/api/products/admin/all':
        return _json({
          'message': 'ok',
          'products': [
            _adminProduct(
              productId: 115,
              nama: 'Aputure Amaran 100d',
              categoryId: 4,
              categoryName: 'Lighting',
              totalStok: 7,
              jumlahCabang: 2,
            ),
            _adminProduct(
              productId: 200,
              nama: 'Sony A7 III',
              categoryId: 1,
              categoryName: 'Kamera',
              totalStok: 1,
              jumlahCabang: 1,
              status: 'inactive',
              harga: '350000.00',
            ),
            // Produk tanpa stok sama sekali (seperti Canon EOS R7).
            _adminProduct(
              productId: 139,
              nama: 'Canon EOS R7 Updated',
              categoryId: 1,
              categoryName: 'Kamera',
              totalStok: 0,
              jumlahCabang: 0,
              status: 'inactive',
              harga: '400000.00',
            ),
          ],
        });

      case '/api/users':
        return _json({'message': 'ok', 'users': _users});

      case '/api/users/2':
        return _json({
          'message': 'ok',
          'user': _users[0],
          'ringkasan': {
            'total_rental': 0,
            'total_belanja': '0.00',
            'total_denda': '0.00',
            'rental_aktif': 0,
            'rental_selesai': 0,
          },
        });

      case '/api/users/6':
        return _json({
          'message': 'ok',
          'user': _users[1],
          'ringkasan': {
            'total_rental': 2,
            'total_belanja': '850000.00',
            'total_denda': '0.00',
            'rental_aktif': 1,
            'rental_selesai': 1,
          },
        });

      case '/api/rentals/admin/3':
        return _json({
          'message': 'ok',
          'rental': {
            'id_rental': 3,
            'username': 'Jaulbotak',
            'email': 'jaul@gmail.com',
            'nama_cabang': 'GetCam Depok',
            'status': 'paid',
          },
          'details': [
            {
              'id_detail': 5,
              'id_product': 115,
              'nama_product': 'Aputure Amaran 100d',
              'foto_product': null,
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

      case '/api/rentals/admin/1':
        return _json({
          'message': 'ok',
          'rental': {
            'id_rental': 1,
            'username': 'zett',
            'email': 'zett@gmail.com',
            'nama_cabang': 'GetCam Depok',
            'status': 'completed',
          },
          'details': [
            {
              'id_detail': 1,
              'id_product': 200,
              'nama_product': 'Sony A7 III',
              'foto_product': null,
              'jumlah': 2,
              'harga_per_hari': '1950000.00',
              'subtotal': '3900000.00',
            },
          ],
          'payment': {
            'id_payment': 1,
            'metode_pembayaran': 'e-wallet',
            'jumlah_bayar': '3900000.00',
            'status': 'success',
            'tanggal_pembayaran': '2026-11-24T04:26:00.000Z',
          },
        });

      case '/api/categories':
        return _json({'message': 'ok', 'categories': categories});

      case '/api/branches/1/products':
        return _json({
          'message': 'ok',
          'branch': _branches[0],
          'products': [
            _branchProduct(
              productId: 115,
              nama: 'Aputure Amaran 100d',
              categoryId: 4,
              categoryName: 'Lighting',
              stockId: 69,
              stok: 2,
            ),
            _branchProduct(
              productId: 200,
              nama: 'Sony A7 III',
              categoryId: 1,
              categoryName: 'Kamera',
              stockId: 70,
              stok: 1,
              status: 'inactive',
              harga: '350000.00',
            ),
          ],
        });

      case '/api/branches/3/products':
        return _json({
          'message': 'ok',
          'branch': _branches[1],
          'products': [
            _branchProduct(
              productId: 115,
              nama: 'Aputure Amaran 100d',
              categoryId: 4,
              categoryName: 'Lighting',
              stockId: 71,
              stok: 5,
            ),
          ],
        });

      case '/api/stocks':
        return _json({
          'message': 'ok',
          'stocks': [
            {
              'id_stock': 69,
              'id_branch': 1,
              'nama_cabang': 'GetCam Depok',
              'id_product': 115,
              'nama_product': 'Aputure Amaran 100d',
              'stok': 2,
            },
            {
              'id_stock': 70,
              'id_branch': 1,
              'nama_cabang': 'GetCam Depok',
              'id_product': 200,
              'nama_product': 'Sony A7 III',
              'stok': 1,
            },
            {
              'id_stock': 71,
              'id_branch': 3,
              'nama_cabang': 'GetCam Bogor',
              'id_product': 115,
              'nama_product': 'Aputure Amaran 100d',
              'stok': 5,
            },
          ],
        });

      case '/api/rentals/admin/all':
        return _json({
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
              'metode_pembayaran': 'transfer',
              'jumlah_bayar': '750000.00',
              'status_pembayaran': 'success',
              'tanggal_pembayaran': '2026-11-30T13:31:00.000Z',
            },
            {
              'id_rental': 1,
              'username': 'zett',
              'email': 'zett@gmail.com',
              'nama_cabang': 'GetCam Depok',
              'tanggal_mulai': '2026-11-29T17:00:00.000Z',
              'tanggal_selesai': '2026-11-24T17:00:00.000Z',
              'tanggal_pengembalian': '2026-11-25T17:00:00.000Z',
              'total_harga': '3900000.00',
              'denda': '250000.00',
              'status': 'completed',
              'created_at': '2026-11-24T04:25:31.000Z',
              'metode_pembayaran': 'e-wallet',
              'jumlah_bayar': '3900000.00',
              'status_pembayaran': 'success',
              'tanggal_pembayaran': '2026-11-24T04:26:00.000Z',
            },
          ],
        });

      case '/api/rentals/3/return':
        returnCalls++;
        return _json({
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
    }

    return _json({'message': 'Endpoint tidak dikenal: $path'}, status: 404);
  }
}

void main() {
  final adminUser = User(
    idUser: 2,
    username: 'habibi',
    email: 'habibi@gmail.com',
    role: 'admin',
  );

  late FakeBackend backend;

  setUp(() {
    backend = FakeBackend();
    SharedPreferences.setMockInitialValues({'auth_token': 'token-uji'});
    AdminService.overrideClient = MockClient((request) async {
      return backend.handle(request);
    });
  });

  tearDown(() {
    AdminService.overrideClient = null;
  });

  Widget wrap(Widget child) {
    return MaterialApp(theme: AppTheme.lightTheme, home: child);
  }

  testWidgets('dashboard admin menampilkan statistik dari API', (tester) async {
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(AdminDashboardScreen(user: adminUser)));
    await tester.pumpAndSettle();

    // 3 produk (termasuk yang tanpa stok), 2 transaksi, pendapatan 4.650.000,
    // denda 250.000, 2 pengguna.
    expect(find.text('Halo, habibi'), findsOneWidget);
    expect(find.text('3'), findsWidgets);
    expect(find.text('Rp 4.650.000'), findsOneWidget);
    expect(find.text('Rp 250.000'), findsOneWidget);
    expect(find.text('2'), findsWidgets);

    // Transaksi terbaru terurut menurun.
    expect(find.text('Rental #3 · Jaulbotak'), findsOneWidget);
    expect(find.text('Rental #1 · zett'), findsOneWidget);
  });

  testWidgets('daftar produk memakai endpoint admin global', (tester) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(const AdminProductListScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Aputure Amaran 100d'), findsOneWidget);
    expect(find.text('Sony A7 III'), findsOneWidget);

    // Produk tanpa baris stok pun ikut tampil.
    expect(find.text('Canon EOS R7 Updated'), findsOneWidget);

    // 7 unit dari 2 cabang, sesuai agregasi backend.
    expect(find.text('7 unit'), findsOneWidget);
    expect(find.text('2 cabang'), findsOneWidget);

    // Hanya satu request produk, bukan satu per cabang.
    expect(
      backend.calls.where((c) => c.contains('/products/admin/all')),
      hasLength(1),
    );
    expect(
      backend.calls.where((c) => c.endsWith('/products') && c.contains('GET')),
      isEmpty,
    );

    // Filter status nonaktif.
    await tester.tap(
      find.descendant(
        of: find.byType(AdminFilterChips),
        matching: find.text('Nonaktif'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sony A7 III'), findsOneWidget);
    expect(find.text('Aputure Amaran 100d'), findsNothing);
  });

  testWidgets('pencarian produk menyaring daftar', (tester) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(const AdminProductListScreen()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'sony');
    await tester.pumpAndSettle();

    expect(find.text('Sony A7 III'), findsOneWidget);
    expect(find.text('Aputure Amaran 100d'), findsNothing);
  });

  testWidgets('daftar penyewaan menampilkan status dan denda', (tester) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(const AdminRentalListScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Rental #3'), findsOneWidget);
    expect(find.text('Rental #1'), findsOneWidget);
    expect(find.widgetWithText(StatusBadge, 'Dibayar'), findsOneWidget);
    expect(find.widgetWithText(StatusBadge, 'Selesai'), findsOneWidget);
    expect(find.text('Denda Rp 250.000'), findsOneWidget);

    // Status pembayaran nyata dari tabel payments.
    expect(find.widgetWithText(StatusBadge, 'Lunas'), findsNWidgets(2));
  });

  testWidgets('detail penyewaan menampilkan rincian barang dan pembayaran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(const AdminRentalListScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rental #3'));
    await tester.pumpAndSettle();

    expect(find.text('Rincian Barang'), findsOneWidget);
    expect(find.text('Aputure Amaran 100d'), findsOneWidget);
    expect(find.text('2 × Rp 125.000 / hari'), findsOneWidget);

    expect(find.text('Pembayaran'), findsOneWidget);
    expect(find.text('transfer'), findsOneWidget);
    expect(find.text('Rp 750.000'), findsWidgets);
  });

  testWidgets('proses pengembalian mengirim request dan menampilkan hasil', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(const AdminRentalListScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rental #3'));
    await tester.pumpAndSettle();

    expect(find.byType(AdminRentalDetailScreen), findsOneWidget);

    await tester.tap(find.text('Proses Pengembalian'));
    await tester.pumpAndSettle();

    // Dialog konfirmasi.
    expect(find.text('Proses Pengembalian?'), findsOneWidget);

    await tester.tap(find.text('Proses'));
    await tester.pumpAndSettle();

    expect(backend.returnCalls, 1);
    expect(find.text('Pengembalian Berhasil'), findsOneWidget);
    expect(find.text('Rp 100.000'), findsWidgets);
    expect(find.text('1 hari'), findsWidgets);
  });

  testWidgets('shell admin hanya memuat layar yang dibuka', (tester) async {
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(AdminShell(user: adminUser)));
    await tester.pumpAndSettle();

    expect(find.byType(AdminDashboardScreen), findsOneWidget);
    expect(find.byType(AdminProductListScreen), findsNothing);

    // Layar Produk belum dibuka, jadi kategori belum pernah diambil.
    expect(
      backend.calls.where((c) => c.contains('/api/categories')),
      isEmpty,
    );

    await tester.tap(find.text('Produk').first);
    await tester.pumpAndSettle();

    expect(find.byType(AdminProductListScreen), findsOneWidget);
    expect(
      backend.calls.where((c) => c.contains('/api/categories')),
      isNotEmpty,
    );
  });

  group('layout layar sempit (390x844)', () {
    /// Ukuran ponsel umum; dipakai untuk mendeteksi overflow.
    void usePhone(WidgetTester tester) {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    testWidgets('dashboard tidak overflow', (tester) async {
      usePhone(tester);

      await tester.pumpWidget(
        wrap(AdminDashboardScreen(user: adminUser)),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Halo, habibi'), findsOneWidget);
    });

    testWidgets('daftar produk tidak overflow', (tester) async {
      usePhone(tester);

      await tester.pumpWidget(wrap(const AdminProductListScreen()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Aputure Amaran 100d'), findsOneWidget);
    });

    testWidgets('daftar penyewaan tidak overflow', (tester) async {
      usePhone(tester);

      await tester.pumpWidget(wrap(const AdminRentalListScreen()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Rental #3'), findsOneWidget);
    });

    testWidgets('detail penyewaan tidak overflow', (tester) async {
      usePhone(tester);

      await tester.pumpWidget(wrap(const AdminRentalListScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rental #3'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      // Tombol pengembalian ada di bawah rincian barang; pastikan tercapai.
      await tester.scrollUntilVisible(
        find.text('Proses Pengembalian'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Proses Pengembalian'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shell memakai drawer di layar sempit', (tester) async {
      usePhone(tester);

      await tester.pumpWidget(wrap(AdminShell(user: adminUser)));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byIcon(Icons.menu_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(Drawer), findsOneWidget);
      expect(find.text('Cabang & Stok'), findsOneWidget);
      expect(find.text('Mode Customer'), findsOneWidget);
    });

    testWidgets('form produk tidak overflow', (tester) async {
      usePhone(tester);

      await tester.pumpWidget(
        wrap(
          const AdminProductFormScreen(
            categories: [
              CategoryModel(id: 1, nama: 'Kamera'),
              CategoryModel(id: 4, nama: 'Lighting'),
            ],
            branches: [
              BranchModel(
                id: 1,
                nama: 'GetCam Depok',
                alamat: 'Jl. Margonda',
                noHp: '0811',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Tambah Produk'), findsOneWidget);

      // Tombol simpan ada di bawah form; pastikan bisa dicapai.
      await tester.scrollUntilVisible(
        find.text('Simpan Produk'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Simpan Produk'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('daftar cabang tidak overflow', (tester) async {
      usePhone(tester);

      await tester.pumpWidget(wrap(const AdminBranchScreen()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('GetCam Depok'), findsOneWidget);
      expect(find.text('Cabang & Stok'), findsOneWidget);
    });

    testWidgets('daftar denda tidak overflow', (tester) async {
      usePhone(tester);

      await tester.pumpWidget(wrap(const AdminFineScreen()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Manajemen Denda'), findsOneWidget);
      // Total denda di kartu ringkasan dan nominal di kartu transaksi.
      expect(find.text('Rp 250.000'), findsWidgets);
    });

    testWidgets('daftar kategori tidak overflow', (tester) async {
      usePhone(tester);

      await tester.pumpWidget(wrap(const AdminCategoryScreen()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Manajemen Kategori'), findsOneWidget);
      expect(find.text('Lighting'), findsOneWidget);
    });

    testWidgets('layar pengguna menampilkan daftar akun nyata', (tester) async {
      usePhone(tester);

      await tester.pumpWidget(wrap(const AdminUserScreen()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Manajemen Pengguna'), findsOneWidget);
      expect(find.text('habibi'), findsOneWidget);
      expect(find.text('Jaulbotak'), findsOneWidget);
    });
  });

  group('CRUD kategori', () {
    testWidgets('menambah kategori baru lewat dialog', (tester) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrap(const AdminCategoryScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kategori'));
      await tester.pumpAndSettle();

      expect(find.text('Tambah Kategori'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama kategori'),
        'Tripod',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Tripod'), findsOneWidget);
      expect(
        backend.calls.where((c) => c == 'POST /api/categories'),
        hasLength(1),
      );
    });

    testWidgets('hapus kategori terpakai ditolak dengan penjelasan', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrap(const AdminCategoryScreen()));
      await tester.pumpAndSettle();

      // Kategori "Kamera" dipakai 2 produk uji.
      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pumpAndSettle();

      expect(find.textContaining('masih dipakai'), findsOneWidget);
      expect(
        backend.calls.where((c) => c.startsWith('DELETE /api/categories')),
        isEmpty,
      );
    });
  });

  group('manajemen pengguna', () {
    testWidgets('membuka detail menampilkan ringkasan penyewaan', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrap(const AdminUserScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Jaulbotak'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Pengguna'), findsOneWidget);
      expect(find.text('Ringkasan Penyewaan'), findsOneWidget);
      expect(find.text('Rp 850.000'), findsOneWidget);
      expect(find.text('Jadikan Administrator'), findsOneWidget);
    });

    testWidgets('mengubah role customer menjadi admin', (tester) async {
      tester.view.physicalSize = const Size(1000, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrap(const AdminUserScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Jaulbotak'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Jadikan Administrator'));
      await tester.pumpAndSettle();

      expect(find.text('Ubah Role Pengguna?'), findsOneWidget);

      await tester.tap(find.text('Ubah Role'));
      await tester.pumpAndSettle();

      expect(
        backend.calls.where((c) => c == 'PUT /api/users/6/role'),
        hasLength(1),
      );
    });
  });

  group('cabang nonaktif', () {
    testWidgets('filter nonaktif menampilkan cabang lama', (tester) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrap(const AdminBranchScreen()));
      await tester.pumpAndSettle();

      expect(find.text('GetCam Depok'), findsOneWidget);
      expect(find.text('GetCam Lama'), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(AdminFilterChips),
          matching: find.text('Nonaktif'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('GetCam Lama'), findsOneWidget);
      expect(find.text('GetCam Depok'), findsNothing);
      expect(find.text('Aktifkan'), findsOneWidget);
    });

    testWidgets('mengedit cabang nonaktif tidak mengaktifkannya kembali', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrap(const AdminBranchScreen()));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(AdminFilterChips),
          matching: find.text('Nonaktif'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      // Status lama harus dipertahankan, bukan dipaksa 'active'.
      expect(backend.branchUpdates, hasLength(1));
      expect(backend.branchUpdates.single['status'], 'inactive');
    });
  });

  group('alur tulis', () {
    testWidgets('menambah produk baru juga membuat stok di cabang', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // Endpoint tulis untuk pengujian ini.
      AdminService.overrideClient = MockClient((request) async {
        final path = request.url.path;

        if (request.method == 'POST' && path == '/api/products') {
          return http.Response(
            jsonEncode({'message': 'ok', 'id_product': 999}),
            201,
            headers: {'content-type': 'application/json'},
          );
        }

        if (request.method == 'POST' && path == '/api/branches/1/products') {
          return http.Response(
            jsonEncode({'message': 'ok'}),
            201,
            headers: {'content-type': 'application/json'},
          );
        }

        return backend.handle(request);
      });

      await tester.pumpWidget(
        wrap(
          AdminProductFormScreen(
            categories: const [CategoryModel(id: 1, nama: 'Kamera')],
            branches: const [
              BranchModel(
                id: 1,
                nama: 'GetCam Depok',
                alamat: 'Jl. Margonda',
                noHp: '0811',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Produk'),
        'Kamera Uji',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Harga Sewa per Hari'),
        '175000',
      );

      await tester.tap(find.text('Simpan Produk'));
      await tester.pumpAndSettle();

      // Form tertutup (pop) berarti produk + stok berhasil dibuat.
      expect(find.byType(AdminProductFormScreen), findsNothing);
    });

    testWidgets('validasi menolak harga nol', (tester) async {
      tester.view.physicalSize = const Size(1000, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        wrap(
          const AdminProductFormScreen(
            categories: [CategoryModel(id: 1, nama: 'Kamera')],
            branches: [
              BranchModel(
                id: 1,
                nama: 'GetCam Depok',
                alamat: 'Jl. Margonda',
                noHp: '0811',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Produk'),
        'Kamera Uji',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Harga Sewa per Hari'),
        '0',
      );

      await tester.tap(find.text('Simpan Produk'));
      await tester.pumpAndSettle();

      expect(find.text('Harga harus lebih dari 0'), findsOneWidget);
      expect(find.byType(AdminProductFormScreen), findsOneWidget);
    });
  });
}
