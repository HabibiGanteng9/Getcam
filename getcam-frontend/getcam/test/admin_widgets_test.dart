import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:getcam/config/theme.dart';
import 'package:getcam/widgets/admin/admin_state_view.dart';
import 'package:getcam/widgets/admin/admin_stat_card.dart';
import 'package:getcam/widgets/admin/status_badge.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: child),
    );
  }

  group('StatusBadge', () {
    testWidgets('menampilkan label status rental berbahasa Indonesia', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(StatusBadge.rental('pending')));

      expect(find.text('Menunggu Pembayaran'), findsOneWidget);
    });

    testWidgets('menampilkan label status aktif produk', (tester) async {
      await tester.pumpWidget(wrap(StatusBadge.aktif('inactive')));

      expect(find.text('Nonaktif'), findsOneWidget);
    });
  });

  group('AdminStatCard', () {
    testWidgets('menampilkan nilai, label, dan hint', (tester) async {
      await tester.pumpWidget(
        wrap(
          const AdminStatCard(
            label: 'Total Produk',
            value: '47',
            icon: Icons.inventory_2_outlined,
            color: AppTheme.accent,
            hint: '46 aktif',
          ),
        ),
      );

      expect(find.text('47'), findsOneWidget);
      expect(find.text('Total Produk'), findsOneWidget);
      expect(find.text('46 aktif'), findsOneWidget);
    });
  });

  group('AdminStateView', () {
    testWidgets('menampilkan loading indicator', (tester) async {
      await tester.pumpWidget(
        wrap(const AdminStateView(isLoading: true)),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('menampilkan pesan error dan tombol coba lagi', (tester) async {
      var retried = 0;

      await tester.pumpWidget(
        wrap(
          AdminStateView(
            error: 'Gagal terhubung ke server',
            onRetry: () => retried++,
          ),
        ),
      );

      expect(find.text('Gagal memuat data'), findsOneWidget);
      expect(find.text('Gagal terhubung ke server'), findsOneWidget);

      await tester.tap(find.text('Coba Lagi'));
      expect(retried, 1);
    });

    testWidgets('menampilkan empty state kustom', (tester) async {
      await tester.pumpWidget(
        wrap(
          const AdminStateView(
            isEmpty: true,
            emptyTitle: 'Belum ada produk',
            emptyMessage: 'Tambahkan produk pertama.',
            emptyIcon: Icons.inventory_2_outlined,
          ),
        ),
      );

      expect(find.text('Belum ada produk'), findsOneWidget);
      expect(find.text('Tambahkan produk pertama.'), findsOneWidget);
    });

    testWidgets('merender child saat data tersedia', (tester) async {
      await tester.pumpWidget(
        wrap(const AdminStateView(child: Text('isi data'))),
      );

      expect(find.text('isi data'), findsOneWidget);
    });
  });
}
