import 'package:flutter_test/flutter_test.dart';
import 'package:getcam/utils/formatters.dart';

void main() {
  group('Formatters.toInt', () {
    test('menangani num', () {
      expect(Formatters.toInt(1500), 1500);
      expect(Formatters.toInt(1500.6), 1501);
    });

    test('menangani string desimal dari MySQL', () {
      expect(Formatters.toInt('3900000.00'), 3900000);
      expect(Formatters.toInt('750000.50'), 750001);
    });

    test('menangani nilai kosong', () {
      expect(Formatters.toInt(null), 0);
      expect(Formatters.toInt(''), 0);
      expect(Formatters.toInt('abc'), 0);
    });
  });

  group('Formatters.rupiah', () {
    test('memakai pemisah ribuan titik', () {
      expect(Formatters.rupiah(1500000), 'Rp 1.500.000');
      expect(Formatters.rupiah('750000.00'), 'Rp 750.000');
    });

    test('nilai kecil tanpa pemisah', () {
      expect(Formatters.rupiah(500), 'Rp 500');
      expect(Formatters.rupiah(0), 'Rp 0');
    });

    test('nilai negatif', () {
      expect(Formatters.rupiah(-25000), '-Rp 25.000');
    });
  });

  group('Formatters tanggal', () {
    test('mengonversi UTC ke tanggal lokal', () {
      // Backend mengirim DATE sebagai tengah malam lokal dalam bentuk UTC.
      expect(
        Formatters.tanggal('2026-11-29T17:00:00.000Z'),
        '30/11/2026',
      );
    });

    test('nilai tidak valid menghasilkan tanda hubung', () {
      expect(Formatters.tanggal(null), '-');
      expect(Formatters.tanggal('bukan tanggal'), '-');
    });

    test('format singkat memakai nama bulan Indonesia', () {
      expect(
        Formatters.tanggalSingkat('2026-11-29T17:00:00.000Z'),
        '30 Nov 2026',
      );
    });

    test('tanggalApi menghasilkan YYYY-MM-DD', () {
      expect(
        Formatters.tanggalApi(DateTime(2026, 3, 7)),
        '2026-03-07',
      );
    });
  });

  group('Formatters.durasiHari', () {
    test('inklusif seperti backend', () {
      expect(
        Formatters.durasiHari(DateTime(2026, 12, 1), DateTime(2026, 12, 1)),
        1,
      );
      expect(
        Formatters.durasiHari(DateTime(2026, 12, 1), DateTime(2026, 12, 3)),
        3,
      );
    });
  });

  group('Formatters.hariTerlambat', () {
    final sekarang = DateTime(2026, 12, 10);

    test('belum lewat tenggat bernilai 0', () {
      expect(
        Formatters.hariTerlambat('2026-12-15', sekarang: sekarang),
        0,
      );
    });

    test('menghitung selisih hari', () {
      expect(
        Formatters.hariTerlambat('2026-12-07', sekarang: sekarang),
        3,
      );
    });

    test('jatuh tempo hari ini bernilai 0', () {
      expect(
        Formatters.hariTerlambat('2026-12-10', sekarang: sekarang),
        0,
      );
    });
  });

  group('Formatters status', () {
    test('label status rental berbahasa Indonesia', () {
      expect(Formatters.statusRental('pending'), 'Menunggu Pembayaran');
      expect(Formatters.statusRental('paid'), 'Dibayar');
      expect(Formatters.statusRental('active'), 'Sedang Disewa');
      expect(Formatters.statusRental('completed'), 'Selesai');
      expect(Formatters.statusRental('cancelled'), 'Dibatalkan');
    });

    test('status tidak dikenal dikembalikan apa adanya', () {
      expect(Formatters.statusRental('unknown'), 'unknown');
      expect(Formatters.statusRental(null), '-');
    });

    test('label status aktif produk', () {
      expect(Formatters.statusAktif('active'), 'Aktif');
      expect(Formatters.statusAktif('inactive'), 'Nonaktif');
    });
  });
}
