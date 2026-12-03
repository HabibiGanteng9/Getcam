import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:getcam/config/theme.dart';
import 'package:getcam/screens/branches/branch_picker_screen.dart';
import 'package:getcam/services/branch_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Backend tiruan untuk daftar cabang.
class FakeBranchBackend {
  final List<String> calls = [];

  /// Respons mentah yang dikirim balik; tes mengatur sendiri isinya.
  http.Response response = http.Response(
    jsonEncode({
      'branches': [
        {
          'id_branch': 1,
          'nama_cabang': 'GetCam Pusat',
          'alamat': 'Jl. Merdeka 1',
          'no_hp': '081200001111',
        },
        {
          'id_branch': 2,
          'nama_cabang': 'GetCam Bandung',
          'alamat': 'Jl. Asia Afrika 2',
          'no_hp': '081200002222',
        },
      ],
    }),
    200,
    headers: {'content-type': 'application/json'},
  );

  Future<http.Response> handle(http.Request request) async {
    calls.add('${request.method} ${request.url.path}');
    return response;
  }
}

void main() {
  late FakeBranchBackend backend;

  setUp(() {
    SharedPreferences.setMockInitialValues({'auth_token': 'token-uji'});
    backend = FakeBranchBackend();
    BranchService.overrideClient = MockClient(backend.handle);
  });

  tearDown(() {
    BranchService.overrideClient = null;
  });

  Widget wrap(Widget child) {
    return MaterialApp(theme: AppTheme.lightTheme, home: child);
  }

  testWidgets('menampilkan daftar cabang dari backend', (tester) async {
    await tester.pumpWidget(wrap(const BranchPickerScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Pilih Cabang'), findsOneWidget);
    expect(find.text('GetCam Pusat'), findsOneWidget);
    expect(find.text('GetCam Bandung'), findsOneWidget);
    expect(find.text('Jl. Merdeka 1'), findsOneWidget);
    expect(backend.calls, ['GET /api/branches']);
  });

  testWidgets('menandai cabang yang sedang dipakai', (tester) async {
    await tester.pumpWidget(
      wrap(const BranchPickerScreen(selectedBranchId: '2')),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    // Satu cabang terpilih, satu lagi masih menawarkan "Pilih".
    expect(find.text('Pilih'), findsOneWidget);
  });

  testWidgets('memilih cabang menyimpan pilihan dan menutup layar', (
    tester,
  ) async {
    bool? hasil;

    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              hasil = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => const BranchPickerScreen(),
                ),
              );
            },
            child: const Text('buka'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('GetCam Bandung'));
    await tester.pumpAndSettle();

    expect(hasil, isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('selected_branch_id'), '2');
    expect(prefs.getString('selected_branch_name'), 'GetCam Bandung');
  });

  testWidgets('gagal memuat menampilkan keadaan gagal dan bisa dicoba lagi', (
    tester,
  ) async {
    backend.response = http.Response(
      jsonEncode({'message': 'Gagal memuat daftar cabang'}),
      500,
      headers: {'content-type': 'application/json'},
    );

    await tester.pumpWidget(wrap(const BranchPickerScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Tidak dapat memuat data'), findsOneWidget);
    expect(find.text('Gagal memuat daftar cabang'), findsOneWidget);

    // Pulihkan backend, lalu tekan Coba Lagi.
    backend.response = http.Response(
      jsonEncode({
        'branches': [
          {
            'id_branch': 3,
            'nama_cabang': 'GetCam Surabaya',
            'alamat': 'Jl. Tunjungan 3',
            'no_hp': '081200003333',
          },
        ],
      }),
      200,
      headers: {'content-type': 'application/json'},
    );

    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('GetCam Surabaya'), findsOneWidget);
    expect(backend.calls.length, 2);
  });

  testWidgets('respons bukan JSON tetap menjadi pesan gagal yang jelas', (
    tester,
  ) async {
    // Server yang jatuh bisa mengirim halaman HTML, bukan JSON.
    backend.response = http.Response('<html>502 Bad Gateway</html>', 502);

    await tester.pumpWidget(wrap(const BranchPickerScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Tidak dapat memuat data'), findsOneWidget);
    expect(find.text('Gagal memuat daftar cabang'), findsOneWidget);
  });

  testWidgets('daftar kosong menampilkan keadaan kosong', (tester) async {
    backend.response = http.Response(
      jsonEncode({'branches': []}),
      200,
      headers: {'content-type': 'application/json'},
    );

    await tester.pumpWidget(wrap(const BranchPickerScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada cabang aktif'), findsOneWidget);
  });
}
