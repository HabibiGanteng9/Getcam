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

  static const List<Map<String, dynamic>> _categories = [
    {'id_category': 1, 'nama_category': 'Kamera', 'deskripsi': 'Kamera mirrorless'},
    {'id_category': 4, 'nama_category': 'Lighting', 'deskripsi': 'Lampu studio'},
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

    switch (path) {
      case '/api/branches':
        return _json({'message': 'ok', 'branches': _branches});

      case '/api/categories':
        return _json({'message': 'ok', 'categories': _categories});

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

    // 2 produk unik (115 dan 200), 2 transaksi, pendapatan 4.650.000,
    // denda 250.000.
    expect(find.text('Halo, habibi'), findsOneWidget);
    expect(find.text('2'), findsWidgets);
    expect(find.text('Rp 4.650.000'), findsOneWidget);
    expect(find.text('Rp 250.000'), findsOneWidget);

    // Transaksi terbaru terurut menurun.
    expect(find.text('Rental #3 · Jaulbotak'), findsOneWidget);
    expect(find.text('Rental #1 · zett'), findsOneWidget);
  });

  testWidgets('daftar produk menggabungkan stok lintas cabang', (tester) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(const AdminProductListScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Aputure Amaran 100d'), findsOneWidget);
    expect(find.text('Sony A7 III'), findsOneWidget);

    // 2 + 5 unit dari dua cabang.
    expect(find.text('7 unit'), findsOneWidget);
    expect(find.text('2 cabang'), findsOneWidget);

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
      expect(find.text('Proses Pengembalian'), findsOneWidget);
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

    testWidgets('layar pengguna menjelaskan keterbatasan', (tester) async {
      usePhone(tester);

      await tester.pumpWidget(wrap(const AdminUserScreen()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Manajemen Pengguna'), findsOneWidget);
      expect(find.textContaining('GET /api/users'), findsOneWidget);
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
