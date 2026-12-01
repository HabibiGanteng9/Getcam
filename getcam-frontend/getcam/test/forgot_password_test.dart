import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:getcam/config/theme.dart';
import 'package:getcam/screens/auth/forgot_password_screen.dart';
import 'package:getcam/screens/auth/login_screen.dart';
import 'package:getcam/services/auth_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Backend tiruan untuk alur lupa password.
class FakeAuthBackend {
  final List<String> calls = [];
  final List<Map<String, dynamic>> bodies = [];

  /// Email yang dianggap terdaftar beserta nomor HP-nya.
  static const email = 'habibi@gmail.com';
  static const noHp = '087845350572';

  http.Response _json(Object body, {int status = 200}) {
    return http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );
  }

  Future<http.Response> handle(http.Request request) async {
    calls.add('${request.method} ${request.url.path}');
    final body = request.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;
    bodies.add(body);

    if (request.url.path == '/api/auth/forgot-password') {
      final email = (body['email'] as String? ?? '').trim().toLowerCase();

      if (email.isEmpty) {
        return _json({'message': 'Email wajib diisi'}, status: 400);
      }

      if (email != FakeAuthBackend.email) {
        return _json({'message': 'Email belum terdaftar'}, status: 404);
      }

      return _json({
        'message': 'Akun ditemukan',
        'no_hp_hint': '0878*****72',
      });
    }

    if (request.url.path == '/api/auth/reset-password') {
      final email = (body['email'] as String? ?? '').trim().toLowerCase();
      final noHp = (body['no_hp'] as String? ?? '').replaceAll(RegExp(r'\D'), '');
      final password = body['password'] as String? ?? '';

      if (password.length < 6) {
        return _json({'message': 'Password minimal 6 karakter'}, status: 400);
      }

      if (email != FakeAuthBackend.email) {
        return _json({'message': 'Email belum terdaftar'}, status: 404);
      }

      if (noHp != FakeAuthBackend.noHp) {
        return _json(
          {'message': 'Nomor HP tidak cocok dengan data akun'},
          status: 401,
        );
      }

      return _json({
        'message': 'Password berhasil diubah. Silakan masuk dengan password baru.',
      });
    }

    return _json({'message': 'Endpoint tidak terduga'}, status: 404);
  }
}

void main() {
  late FakeAuthBackend backend;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    backend = FakeAuthBackend();
    AuthService.overrideClient = MockClient(backend.handle);
  });

  tearDown(() {
    AuthService.overrideClient = null;
  });

  Widget wrap(Widget child) {
    return MaterialApp(theme: AppTheme.lightTheme, home: child);
  }

  Future<void> isi(WidgetTester tester, String hint, String value) async {
    await tester.enterText(
      find.widgetWithText(TextFormField, hint),
      value,
    );
  }

  /// Label di atas kolom bukan bagian dari `TextFormField`, jadi tes
  /// memakai teks petunjuk di dalam kolom.
  const emailHint = 'nama@email.com';
  const noHpHint = '08xxxxxxxxxx';
  const passwordHint = 'Minimal 6 karakter';
  const confirmHint = 'Ketik ulang password';

  group('AuthService lupa password', () {
    test('forgotPassword mengembalikan petunjuk nomor HP', () async {
      final response = await AuthService().forgotPassword(
        email: FakeAuthBackend.email,
      );

      expect(response.isSuccess, isTrue);
      expect(response.phoneHint, '0878*****72');
      expect(backend.calls, ['POST /api/auth/forgot-password']);
      expect(backend.bodies.single['email'], FakeAuthBackend.email);
    });

    test('forgotPassword meneruskan pesan email tidak terdaftar', () async {
      final response = await AuthService().forgotPassword(
        email: 'tidakada@gmail.com',
      );

      expect(response.isSuccess, isFalse);
      expect(response.message, 'Email belum terdaftar');
      expect(response.statusCode, 404);
    });

    test('resetPassword sukses dengan email dan nomor HP cocok', () async {
      final response = await AuthService().resetPassword(
        email: FakeAuthBackend.email,
        noHp: FakeAuthBackend.noHp,
        password: 'barupassword',
      );

      expect(response.isSuccess, isTrue);
      expect(backend.calls, ['POST /api/auth/reset-password']);
      expect(backend.bodies.single['no_hp'], FakeAuthBackend.noHp);
    });

    test('resetPassword menolak nomor HP yang tidak cocok', () async {
      final response = await AuthService().resetPassword(
        email: FakeAuthBackend.email,
        noHp: '081200001111',
        password: 'barupassword',
      );

      expect(response.isSuccess, isFalse);
      expect(response.message, 'Nomor HP tidak cocok dengan data akun');
      expect(response.statusCode, 401);
    });
  });

  group('layar lupa password', () {
    testWidgets('langkah 1 memvalidasi email kosong', (tester) async {
      await tester.pumpWidget(wrap(const ForgotPasswordScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();

      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(backend.calls, isEmpty);
    });

    testWidgets('langkah 1 menolak email yang tidak terdaftar', (tester) async {
      await tester.pumpWidget(wrap(const ForgotPasswordScreen()));
      await tester.pumpAndSettle();

      await isi(tester, emailHint, 'salah@gmail.com');
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();

      expect(find.text('Email belum terdaftar'), findsOneWidget);
      expect(find.text('Lanjutkan'), findsOneWidget);
    });

    testWidgets('langkah 1 lanjut ke langkah 2 dengan petunjuk nomor HP', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const ForgotPasswordScreen()));
      await tester.pumpAndSettle();

      await isi(tester, emailHint, FakeAuthBackend.email);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();

      expect(find.text('Buat Password Baru'), findsOneWidget);
      expect(find.textContaining('0878*****72'), findsOneWidget);
      expect(find.text('Simpan Password'), findsOneWidget);
    });

    testWidgets('langkah 2 menolak konfirmasi password yang berbeda', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const ForgotPasswordScreen()));
      await tester.pumpAndSettle();

      await isi(tester, emailHint, FakeAuthBackend.email);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();

      await isi(tester, noHpHint, FakeAuthBackend.noHp);
      await isi(tester, passwordHint, 'barupassword');
      await isi(tester, confirmHint, 'bedapassword');

      await tester.tap(find.text('Simpan Password'));
      await tester.pumpAndSettle();

      expect(find.text('Password tidak sama'), findsOneWidget);
      expect(
        backend.calls.where((c) => c.contains('reset-password')),
        isEmpty,
      );
    });

    testWidgets('langkah 2 menampilkan pesan backend saat nomor HP salah', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const ForgotPasswordScreen()));
      await tester.pumpAndSettle();

      await isi(tester, emailHint, FakeAuthBackend.email);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();

      await isi(tester, noHpHint, '081200001111');
      await isi(tester, passwordHint, 'barupassword');
      await isi(tester, confirmHint, 'barupassword');

      await tester.tap(find.text('Simpan Password'));
      await tester.pumpAndSettle();

      expect(
        find.text('Nomor HP tidak cocok dengan data akun'),
        findsOneWidget,
      );
    });

    testWidgets('alur lengkap berhasil mengganti password', (tester) async {
      await tester.pumpWidget(wrap(const ForgotPasswordScreen()));
      await tester.pumpAndSettle();

      await isi(tester, emailHint, FakeAuthBackend.email);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();

      await isi(tester, noHpHint, FakeAuthBackend.noHp);
      await isi(tester, passwordHint, 'barupassword');
      await isi(tester, confirmHint, 'barupassword');

      await tester.tap(find.text('Simpan Password'));
      await tester.pumpAndSettle();

      expect(find.text('Password berhasil diubah'), findsOneWidget);
      expect(find.text('Kembali ke Halaman Masuk'), findsOneWidget);
      expect(backend.bodies.last['password'], 'barupassword');
    });

    testWidgets('layar tidak overflow di ponsel sempit', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrap(const ForgotPasswordScreen()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Lupa Password?'), findsOneWidget);
    });
  });

  group('tautan dari halaman masuk', () {
    testWidgets('tombol Lupa Password membuka layar baru', (tester) async {
      await tester.pumpWidget(wrap(const LoginScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lupa Password?'));
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordScreen), findsOneWidget);
      expect(find.text('Lanjutkan'), findsOneWidget);
    });
  });
}
