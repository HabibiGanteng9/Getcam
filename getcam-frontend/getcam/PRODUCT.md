# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

Dua peran dalam satu aplikasi:

- **Penyewa (customer)** — orang yang butuh kamera, lensa, atau lighting untuk
  durasi tertentu (produksi konten, acara, tugas kuliah). Mereka memakai ponsel,
  sering di perjalanan, dan ingin tahu ketersediaan barang di cabang terdekat
  beserta harga per hari sebelum memutuskan.
- **Pengelola (admin)** — staf GetCam yang mengurus katalog, stok per cabang,
  pengguna, penyewaan, dan denda. Mereka memakai layar lebar maupun ponsel saat
  melayani pelanggan di toko.

## Product Purpose

GetCam adalah aplikasi penyewaan kamera dan perlengkapan fotografi. Penyewa
mencari barang, memilih cabang, menentukan tanggal, membayar, lalu mengambil
barang. Admin memastikan stok dan status penyewaan selalu akurat.

Keberhasilan berarti: penyewa bisa menyelesaikan sewa tanpa bertanya lewat
chat, dan admin bisa menjawab "barang ini ada di cabang mana" dalam hitungan
detik.

## Positioning

Stok dihitung per cabang, bukan nasional. Satu produk bisa tersedia di beberapa
cabang dengan jumlah berbeda, dan katalog customer hanya menampilkan barang yang
benar-benar ada di cabang yang dipilih. Harga sewa dinyatakan per hari, dan
denda keterlambatan dihitung server, bukan diperkirakan aplikasi.

## Operating Context

- Penyewaan punya rentang tanggal (mulai–selesai) dan satu cabang pengambilan.
- Pembayaran dicatat terpisah dari penyewaan (metode, jumlah, status, tanggal).
- Pengembalian diproses admin; server menghitung denda
  `hari terlambat × jumlah barang × Rp 50.000`.
- Cabang bisa dinonaktifkan tanpa menghapus riwayat penyewaan atau stoknya.
- Backend berjalan di `http://localhost:3000/api` saat pengembangan.

## Capabilities and Constraints

Sudah berjalan dan harus dipertahankan:

- Auth: daftar, masuk, lupa password (verifikasi nomor HP terdaftar).
- Customer: pilih cabang, katalog per cabang, detail produk, keranjang,
  pembayaran, riwayat penyewaan, detail penyewaan.
- Admin: dashboard, produk, kategori, cabang & stok, pengguna, penyewaan, denda.

Batasan teknis:

- Skema database **tidak boleh diubah**. Tabel `users` tidak punya kolom status,
  sehingga akun tidak bisa dinonaktifkan; `rentals_ibfk_1` melarang menghapus
  pengguna yang punya riwayat.
- Backend belum punya layanan email; verifikasi memakai nomor HP.
- Upload foto produk memakai Cloudinary dan sedang terblokir izin API key.
- Flutter 3.44 / Dart 3.12, target web, Windows, Android.

Belum diputuskan:

- Apakah akan ada reset password lewat email/OTP di masa depan.

## Brand Commitments

- Nama produk: **GetCam**, ditulis huruf kecil `getcam` pada wordmark.
- Warna identitas: Primary `#101B2D`, Secondary `#1C2D45`, Accent `#3B82F6`,
  Background `#F8FAFC`.
- Tipografi: Poppins (judul dan teks antarmuka), Inter sebagai pasangan.
- Nada bicara: bahasa Indonesia, langsung, tidak berlebihan, memakai "Anda".

## Evidence on Hand

- 47 produk nyata, 10 kategori, 4 cabang aktif, 9 pengguna, 3 penyewaan.
- Mockup 21 layar sebagai acuan visual (diberikan user, tidak disimpan di repo).
- Tidak ada testimoni, studi kasus, atau angka pemasaran. Jangan mengarang.

## Product Principles

1. **Stok adalah kebenaran.** Jangan pernah menampilkan barang yang tidak ada di
   cabang terpilih, dan jangan mengarang ketersediaan.
2. **Satu alur, tanpa jalan buntu.** Setiap layar punya keadaan memuat, kosong,
   dan gagal yang jelas, dengan jalan keluar yang bisa ditekan.
3. **Admin dan penyewa satu keluarga.** Dua peran boleh berbeda tata letak, tapi
   harus terasa satu aplikasi.
4. **Angka harus bisa ditelusuri.** Setiap nominal yang tampil berasal dari
   backend, dan dasar perhitungannya dijelaskan bila tidak jelas.
5. **Jangan menampilkan yang belum ada.** Lebih baik menjelaskan batasan
   daripada menampilkan tombol yang tidak melakukan apa-apa.

## Accessibility & Inclusion

- Target ukuran sentuh minimal 44×44 dp.
- Kontras teks minimal 4.5:1 pada latar terang.
- Seluruh keadaan kosong dan gagal harus terbaca oleh pembaca layar (label teks,
  bukan hanya ikon).
- Layout harus tetap utuh pada lebar 320 dp.
