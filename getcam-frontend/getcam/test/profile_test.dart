import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:getcam/config/theme.dart';
import 'package:getcam/models/user_model.dart';
import 'package:getcam/screens/profile/edit_profile_screen.dart';
import 'package:getcam/services/auth_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Backend tiruan untuk layar edit profil.
class FakeProfileBackend {
  final List<String> calls = [];
  final List<Map<String, dynamic>> bodies = [];

  Map<String, dynamic> profile = {
    'id_user': 2,
    'username': 'habibi',
    'email': 'habibi@gmail.com',
    'no_hp': '087845350572',
    'alamat': 'Jl. Merdeka 1',
    'role': 'customer',
  };

  /// Bila diisi, `PUT` mengembalikan status ini beserta pesannya.
  int? putErrorStatus;
  String putErrorMessage = 'Gagal menyimpan profil';

  http.Response _json(Object body, {int status = 200}) {
    return http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );
  }

  Future<http.Response> handle(http.Request request) async {
    calls.add('${request.method} ${request.url.path}');

    if (request.method == 'GET' && request.url.path == '/api/users/profile') {
      return _json({'user': profile});
    }

    if (request.method == 'PUT' && request.url.path == '/api/users/profile') {
      final body = request.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(request.body) as Map<String, dynamic>;
      bodies.add(body);

      final status = putErrorStatus;
      if (status != null) {
        return _json({'message': putErrorMessage}, status: status);
      }

      profile = {
        ...profile,
        'username': body['username'],
        'no_hp': body['no_hp'],
        'alamat': body['alamat'],
      };

      return _json({
        'message': 'Profil berhasil diperbarui',
        'user': profile,
      });
    }

    return _json({'message': 'Endpoint tidak terduga'}, status: 404);
  }
}

void main() {
  late FakeProfileBackend backend;

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'token-uji',
      'user_data': jsonEncode({
        'id_user': 2,
        'username': 'habibi',
        'email': 'habibi@gmail.com',
        'role': 'customer',
      }),
    });
    backend = FakeProfileBackend();
    AuthService.overrideClient = MockClient(backend.handle);
  });

  tearDown(() {
    AuthService.overrideClient = null;
  });

  Widget wrap(Widget child) {
    return MaterialApp(theme: AppTheme.lightTheme, home: child);
  }

  User sessionUser() => User(
        idUser: 2,
        username: 'habibi',
        email: 'habibi@gmail.com',
        role: 'customer',
      );

  testWidgets('memuat data profil yang tersimpan ke dalam formulir', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(EditProfileScreen(user: sessionUser())));
    await tester.pumpAndSettle();

    expect(find.text('Edit Profil'), findsOneWidget);
    expect(find.text('Data Akun'), findsOneWidget);
    expect(find.text('087845350572'), findsOneWidget);
    expect(find.text('Jl. Merdeka 1'), findsOneWidget);
    expect(backend.calls, ['GET /api/users/profile']);
  });

  testWidgets('menjelaskan bahwa email tidak dapat diubah di sini', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(EditProfileScreen(user: sessionUser())));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Email dipakai untuk masuk'),
      findsOneWidget,
    );
    // Tidak ada kolom email yang bisa diketik.
    expect(find.widgetWithText(TextFormField, 'habibi@gmail.com'), findsNothing);
  });

  testWidgets('menyimpan perubahan dan mengembalikan profil baru', (
    tester,
  ) async {
    User? hasil;

    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              hasil = await Navigator.of(context).push<User>(
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(user: sessionUser()),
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

    await tester.enterText(
      find.widgetWithText(TextFormField, 'habibi'),
      'habibi baru',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, '08xxxxxxxxxx'),
      '081234567890',
    );

    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(backend.calls, [
      'GET /api/users/profile',
      'PUT /api/users/profile',
    ]);
    expect(backend.bodies.single['username'], 'habibi baru');
    expect(backend.bodies.single['no_hp'], '081234567890');

    expect(hasil?.username, 'habibi baru');
  });

  testWidgets('menolak nama yang terlalu pendek sebelum menghubungi server', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(EditProfileScreen(user: sessionUser())));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'habibi'),
      'ab',
    );

    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(find.text('Minimal 3 karakter'), findsOneWidget);
    expect(backend.calls, ['GET /api/users/profile']);
  });

  testWidgets('menampilkan pesan galat dari API saat penyimpanan gagal', (
    tester,
  ) async {
    backend.putErrorStatus = 400;
    backend.putErrorMessage = 'Nama pengguna wajib diisi';

    await tester.pumpWidget(wrap(EditProfileScreen(user: sessionUser())));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(find.text('Nama pengguna wajib diisi'), findsOneWidget);
    // Tetap di layar edit, tidak menutup halaman.
    expect(find.text('Simpan Perubahan'), findsOneWidget);
  });
}
