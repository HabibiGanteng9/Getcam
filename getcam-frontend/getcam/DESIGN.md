# Design

<!-- impeccable:design-schema 1 -->

## World

**Ruang terang yang tenang.** Latar putih bersih, abu sangat muda untuk blok
sekunder, dan satu biru tegas untuk satu-satunya tindakan yang ingin ditekan.
Tidak ada gradien dekoratif, tidak ada bayangan tebal, tidak ada warna aksen
kedua. Ketenangan itu yang membuat foto produk dan angka uang menonjol.

Rujukan bentuk: formulir cetak dan struk. Garis rambut 1 px memisahkan bagian,
label kecil di atas nilai besar, dan setiap baris ringkasan punya pasangan
label–nilai yang rata kanan.

Mode permukaan: **Operate** untuk seluruh aplikasi. Orang datang untuk
menyelesaikan sewa atau mengurus stok, bukan untuk mengagumi layar.

## Color

| Token | Nilai | Pakai |
|---|---|---|
| `ink` | `#0F172A` | Judul, nilai penting |
| `inkSoft` | `#475569` | Teks isi |
| `muted` | `#94A3B8` | Label, placeholder, ikon pasif |
| `line` | `#E2E8F0` | Garis rambut, batas kartu |
| `surface` | `#FFFFFF` | Latar utama, kartu |
| `canvas` | `#F8FAFC` | Latar halaman, blok sekunder |
| `accent` | `#3B82F6` | Biru identitas: isian besar, ilustrasi, penanda merek |
| `accentStrong` | `#2563EB` | Tombol utama, tautan, pilihan aktif (kontras 5.2:1) |
| `accentSoft` | `#EFF6FF` | Latar pilihan aktif, catatan info |
| `success` | `#16A34A` | Lunas, selesai, berhasil |
| `successSoft` | `#F0FDF4` | Latar badge sukses |
| `warning` | `#B45309` | Denda, menunggu |
| `warningSoft` | `#FFFBEB` | Latar badge peringatan |
| `danger` | `#DC2626` | Gagal, hapus, keluar |
| `dangerSoft` | `#FEF2F2` | Latar badge gagal |

Aturan: biru hanya untuk tindakan utama atau pilihan aktif. Badge memakai
pasangan `*Soft` sebagai latar dan warna pekat sebagai teks. Tidak ada teks
putih di atas warna terang.

## Type

Poppins untuk seluruh antarmuka. Skala:

| Peran | Ukuran / bobot / tinggi baris |
|---|---|
| Judul layar | 20 / 600 / 1.3 |
| Judul bagian | 14 / 600 / 1.4 |
| Judul kartu | 13 / 600 / 1.4 |
| Isi | 13 / 400 / 1.55 |
| Label kecil | 11 / 500 / 1.4 |
| Keterangan | 10 / 400 / 1.5 |
| Angka besar | 26 / 700 / 1.2 |
| Harga di kartu | 13 / 600 / 1.3 |

Angka uang memakai `fontFeatures: tabularFigures` agar kolom nominal rata.

## Shape and Space

- Radius: kartu 16, tombol dan kolom input 12, chip 999, badge 6.
- Jarak: kelipatan 4. Padding layar 20 kiri-kanan. Jarak antar bagian 16,
  antar kartu 12, di dalam kartu 16.
- Tinggi tombol utama 50. Tinggi kolom input 52. Ukuran sentuh minimum 44.
- Garis rambut 1 px `line` untuk memisahkan baris di dalam kartu; kartu tidak
  memakai bayangan, hanya batas.

## Components

- **Top bar** — wordmark `getcam` di kiri, ikon keranjang dengan badge jumlah di
  kanan. Tanpa judul tengah pada layar beranda; layar dalam memakai tombol
  kembali dan judul.
- **Bottom nav** — empat butir: Beranda, Katalog, Riwayat, Profil. Ikon terisi
  saat aktif, warna `accentStrong`; label 10 px.
- **Kartu produk** — gambar 4:3 dengan radius 12, nama dua baris, harga per hari,
  dan stok tersisa. Baris daftar memakai gambar 64×64.
- **Chip filter** — pil dengan batas `line`; yang aktif berlatar `accentStrong` dan
  teks putih.
- **Badge status** — pil kecil `*Soft` + teks pekat + titik 6 px.
- **Baris ringkasan** — label `muted` di kiri, nilai `ink` di kanan, tinggi 28.
- **Tombol utama** — penuh lebar, `accentStrong`, radius 12, teks putih 15/600.
- **Tombol sekunder** — garis `line`, teks `ink`.
- **Keadaan kosong / gagal** — ikon dalam lingkaran 64 px berlatar `canvas`,
  judul 15/600, keterangan 12 `muted`, satu tombol tindakan.
- **Langkah** — penanda 1–2–3 berupa garis mendatar; langkah aktif `accentStrong`,
  selesai `success`, belum `line`.

## Motion

Hanya transisi bawaan Material: 200 ms untuk perubahan warna dan opacity,
300 ms untuk masuknya layar. Tidak ada animasi dekoratif. Kerangka pemuatan
memakai denyut opacity 900 ms.

## Voice

Kalimat pendek, kata kerja di depan. Tombol menyebut akibatnya: "Lanjutkan",
"Bayar Sekarang", "Simpan Perubahan". Pesan gagal menjelaskan apa yang bisa
dilakukan berikutnya, bukan hanya menyalahkan.
