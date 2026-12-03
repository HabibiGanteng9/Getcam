import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:getcam/config/theme.dart';
import 'package:getcam/models/product_model.dart';
import 'package:getcam/services/cart_service.dart';
import 'package:getcam/widgets/common/app_button.dart';
import 'package:getcam/widgets/common/app_card.dart';
import 'package:getcam/widgets/common/app_state_views.dart';
import 'package:getcam/widgets/common/app_text_field.dart';
import 'package:getcam/widgets/customer/product_card.dart';
import 'package:getcam/widgets/customer/quantity_stepper.dart';
import 'package:getcam/widgets/customer/status_badge.dart';

/// Widget customer dan komponen bersama tidak boleh bergantung pada jaringan,
/// jadi seluruh tes di sini memakai data tetap.
void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: child),
    );
  }

  /// Kartu katalog didesain untuk lebar kolom kisi, jadi tes perlu
  /// memberi batas lebar agar tata letaknya sama seperti di aplikasi.
  Widget wrapCard(Widget child) {
    return wrap(SizedBox(width: 180, child: child));
  }

  Product product({
    int id = 1,
    String name = 'Canon EOS R7',
    double price = 150000,
    int stock = 3,
    String category = 'Kamera',
    String? imageUrl,
  }) {
    return Product(
      id: id,
      name: name,
      pricePerDay: price,
      categoryName: category,
      stock: stock,
      imageUrl: imageUrl,
    );
  }

  group('ProductGridCard', () {
    testWidgets('menampilkan nama, harga per hari, dan sisa stok', (
      tester,
    ) async {
      await tester.pumpWidget(wrapCard(ProductGridCard(product: product())));

      expect(find.text('Canon EOS R7'), findsOneWidget);
      expect(find.text('Rp 150.000'), findsOneWidget);
      expect(find.text('/hari'), findsOneWidget);
      expect(find.text('Stok 3'), findsOneWidget);
    });

    testWidgets('stok habis ditandai, bukan angka nol', (tester) async {
      await tester.pumpWidget(
        wrapCard(ProductGridCard(product: product(stock: 0))),
      );

      expect(find.text('Stok habis'), findsOneWidget);
      expect(find.text('Stok 0'), findsNothing);
    });

    testWidgets('meneruskan ketukan ke pemanggil', (tester) async {
      var tapped = 0;

      await tester.pumpWidget(
        wrapCard(ProductGridCard(product: product(), onTap: () => tapped++)),
      );

      await tester.tap(find.byType(ProductGridCard));
      expect(tapped, 1);
    });
  });

  group('ProductRow', () {
    testWidgets('menampilkan harga per hari dalam satu baris', (tester) async {
      await tester.pumpWidget(wrap(ProductRow(product: product())));

      expect(find.text('Canon EOS R7'), findsOneWidget);
      expect(find.text('Rp 150.000/hari'), findsOneWidget);
    });
  });

  group('RentalStatusBadge', () {
    testWidgets('memakai label Indonesia untuk tiap status', (tester) async {
      await tester.pumpWidget(
        wrap(
          const Column(
            children: [
              RentalStatusBadge(status: 'pending'),
              RentalStatusBadge(status: 'paid'),
              RentalStatusBadge(status: 'active'),
              RentalStatusBadge(status: 'completed'),
              RentalStatusBadge(status: 'cancelled'),
            ],
          ),
        ),
      );

      expect(find.text('Menunggu Pembayaran'), findsOneWidget);
      expect(find.text('Dibayar'), findsOneWidget);
      expect(find.text('Sedang Disewa'), findsOneWidget);
      expect(find.text('Selesai'), findsOneWidget);
      expect(find.text('Dibatalkan'), findsOneWidget);
    });

    testWidgets('label khusus menimpa label bawaan', (tester) async {
      await tester.pumpWidget(
        wrap(const RentalStatusBadge(status: 'paid', label: 'Lunas')),
      );

      expect(find.text('Lunas'), findsOneWidget);
      expect(find.text('Dibayar'), findsNothing);
    });
  });

  group('StepIndicator', () {
    testWidgets('menampilkan semua langkah dan nomor urut', (tester) async {
      await tester.pumpWidget(
        wrap(
          const StepIndicator(
            labels: ['Tanggal', 'Data', 'Bayar'],
            currentIndex: 1,
          ),
        ),
      );

      expect(find.text('Tanggal'), findsOneWidget);
      expect(find.text('Data'), findsOneWidget);
      expect(find.text('Bayar'), findsOneWidget);

      // Langkah pertama sudah selesai: ditandai centang, bukan angka 1.
      expect(find.text('1'), findsNothing);
      expect(find.text('2'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });
  });

  group('QuantityStepper', () {
    testWidgets('tombol kurang mati saat nilai di batas minimum', (
      tester,
    ) async {
      var value = 1;

      await tester.pumpWidget(
        wrap(
          StatefulBuilder(
            builder: (context, setState) => QuantityStepper(
              value: value,
              min: 1,
              max: 5,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      );

      await tester.tap(find.byTooltip('Kurangi jumlah'));
      expect(value, 1, reason: 'tidak boleh turun di bawah min');

      await tester.tap(find.byTooltip('Tambah jumlah'));
      expect(value, 2);
    });

    testWidgets('tombol tambah berhenti di batas maksimum', (tester) async {
      var value = 4;

      await tester.pumpWidget(
        wrap(
          StatefulBuilder(
            builder: (context, setState) => QuantityStepper(
              value: value,
              max: 5,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      );

      await tester.tap(find.byTooltip('Tambah jumlah'));
      expect(value, 5);

      await tester.tap(find.byTooltip('Tambah jumlah'));
      expect(value, 5, reason: 'tidak boleh melewati max');
    });

    testWidgets('tanpa onChanged tombol tidak bisa ditekan', (tester) async {
      await tester.pumpWidget(wrap(const QuantityStepper(value: 2)));

      expect(find.text('2'), findsOneWidget);

      final icons = tester
          .widgetList<Icon>(find.byType(Icon))
          .map((icon) => icon.color)
          .toList();

      // Kedua ikon berwarna muted menandakan tombol nonaktif.
      expect(icons.every((color) => color == AppTheme.muted), isTrue);
    });
  });

  group('AppButton', () {
    testWidgets('menampilkan label dan memanggil aksi', (tester) async {
      var tapped = 0;

      await tester.pumpWidget(
        wrap(AppButton(label: 'Masuk', onPressed: () => tapped++)),
      );

      await tester.tap(find.text('Masuk'));
      expect(tapped, 1);
    });

    testWidgets('saat memuat menampilkan spinner dan mengunci tombol', (
      tester,
    ) async {
      var tapped = 0;

      await tester.pumpWidget(
        wrap(
          AppButton(
            label: 'Masuk',
            onPressed: () => tapped++,
            isLoading: true,
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Masuk'), findsNothing);

      await tester.tap(find.byType(ElevatedButton));
      expect(tapped, 0);
    });

    testWidgets('varian sekunder memakai garis, bukan isian penuh', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          AppButton.secondary(label: 'Batal', onPressed: () {}),
        ),
      );

      expect(find.byType(OutlinedButton), findsOneWidget);
      expect(find.byType(ElevatedButton), findsNothing);
    });
  });

  group('AppTextField', () {
    testWidgets('menampilkan label dan tanda wajib', (tester) async {
      await tester.pumpWidget(
        wrap(const AppTextField(label: 'Email', required: true)),
      );

      expect(find.text('Email'), findsOneWidget);
      expect(find.text('*'), findsOneWidget);
    });

    testWidgets('validator menampilkan pesan kesalahan', (tester) async {
      final formKey = GlobalKey<FormState>();

      await tester.pumpWidget(
        wrap(
          Form(
            key: formKey,
            child: AppTextField(
              label: 'Email',
              validator: (value) =>
                  (value ?? '').isEmpty ? 'Email wajib diisi' : null,
            ),
          ),
        ),
      );

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();

      expect(find.text('Email wajib diisi'), findsOneWidget);
    });
  });

  group('AppCard dan AppInfoRow', () {
    testWidgets('baris info menampilkan label dan nilai', (tester) async {
      await tester.pumpWidget(
        wrap(
          const AppCard(
            child: AppInfoRow(label: 'Total', value: 'Rp 450.000', strong: true),
          ),
        ),
      );

      expect(find.text('Total'), findsOneWidget);
      expect(find.text('Rp 450.000'), findsOneWidget);
    });

    testWidgets('judul bagian menampilkan aksi di kanan', (tester) async {
      var tapped = 0;

      await tester.pumpWidget(
        wrap(
          AppSectionHeader(
            title: 'Rekomendasi',
            actionLabel: 'Lihat semua',
            onAction: () => tapped++,
          ),
        ),
      );

      expect(find.text('Rekomendasi'), findsOneWidget);

      await tester.tap(find.text('Lihat semua'));
      expect(tapped, 1);
    });
  });

  group('Keadaan kosong dan gagal', () {
    testWidgets('keadaan kosong menampilkan satu jalan keluar', (tester) async {
      var retried = 0;

      await tester.pumpWidget(
        wrap(
          AppEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Belum ada penyewaan',
            message: 'Sewa kamera pertama Anda.',
            actionLabel: 'Muat Ulang',
            onAction: () => retried++,
          ),
        ),
      );

      expect(find.text('Belum ada penyewaan'), findsOneWidget);
      expect(find.text('Sewa kamera pertama Anda.'), findsOneWidget);

      await tester.tap(find.text('Muat Ulang'));
      expect(retried, 1);
    });

    testWidgets('keadaan gagal meneruskan pesan dari API', (tester) async {
      await tester.pumpWidget(
        wrap(const AppErrorState(message: 'Gagal memuat produk (500)')),
      );

      expect(find.text('Tidak dapat memuat data'), findsOneWidget);
      expect(find.text('Gagal memuat produk (500)'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsNothing);
    });
  });

  group('CartService', () {
    setUp(() => CartService.instance.clear());

    test('menambah produk yang sama menambah jumlah, bukan baris baru', () {
      final cart = CartService.instance;
      final item = product(stock: 5);

      cart.addProduct(item, '1');
      cart.addProduct(item, '1', quantity: 2);

      expect(cart.items.length, 1);
      expect(cart.items.first.quantity, 3);
      expect(cart.totalItems, 3);
    });

    test('jumlah tidak melebihi stok produk', () {
      final cart = CartService.instance;

      cart.addProduct(product(stock: 2), '1', quantity: 5);

      expect(cart.items.first.quantity, 2);

      cart.increase(1);
      expect(cart.items.first.quantity, 2);
    });

    test('mengurangi jumlah di angka satu menghapus baris', () {
      final cart = CartService.instance;

      cart.addProduct(product(), '1');
      cart.decrease(1);

      expect(cart.items, isEmpty);
      expect(cart.isEmpty, isTrue);
    });

    test('berpindah cabang mengosongkan keranjang', () {
      final cart = CartService.instance;

      cart.addProduct(product(id: 1), '1');
      cart.addProduct(product(id: 2, name: 'Sony A7'), '2');

      expect(cart.items.length, 1);
      expect(cart.items.first.product.id, 2);
    });

    test('total harga mengalikan jumlah dengan harga harian', () {
      final cart = CartService.instance;

      cart.addProduct(product(price: 150000), '1', quantity: 2);

      expect(cart.totalPrice, 300000);
    });
  });
}
