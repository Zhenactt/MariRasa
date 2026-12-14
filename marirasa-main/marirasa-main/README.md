# MariRasa

Aplikasi Flutter untuk pelanggan dan mitra penjual MariRasa.

Dokumentasi lengkap fitur, teknologi, struktur database, alur, akun demo, dan cakupan MVP tersedia di [DESKRIPSI_APLIKASI.md](DESKRIPSI_APLIKASI.md).

Lapisan layar mengikuti pemisahan Model–View–Presenter: layar tidak mengakses repository langsung; Presenter menjalankan logika dan akses data, lalu memperbarui View melalui kontrak.

## Penyimpanan data

Aplikasi menggunakan SQLite melalui `sqflite` pada perangkat mobile. Data bisnis disimpan dalam tabel terpisah dengan relasi foreign key, bukan satu blob JSON. Build web menyimpan data secara lokal di browser. Database dibuat otomatis saat aplikasi pertama kali dibuka, lalu data awal yang sudah ada di aplikasi dimasukkan sebagai data awal.

Data yang tersimpan mencakup akun lokal, profil dan jam operasional toko, menu, katalog pelanggan, keranjang, pesanan aktif dan riwayat, percakapan, serta saldo dan koin contoh. Perubahan menu mitra diterapkan ke katalog pelanggan, sedangkan perubahan status pesanan disimpan pada sisi pelanggan dan mitra.

Data tetap tersimpan pada perangkat atau browser yang sama. Sinkronisasi antarperangkat belum tersedia karena arsip proyek tidak menyertakan konfigurasi layanan backend.

Katalog mendukung banyak toko. Setiap produk memiliki `storeId`, dan setiap toko mitra memiliki `sellerId`. Menu, profil, dan pesanan mitra disimpan terpisah berdasarkan akun mitra. Kredensial pelanggan dan mitra memakai satu akun: pelanggan dapat langsung masuk lewat mode mitra memakai email dan kata sandi yang sama. Jika akun belum memiliki toko, aplikasi menyiapkan toko tertutup agar pemilik dapat melengkapi profilnya sebelum dibuka. Mitra juga dapat masuk ke mode pelanggan memakai kredensial yang sama.

Rincian tabel fisik SQLite dan struktur entitas data ada di [DATABASE_SCHEMA.md](DATABASE_SCHEMA.md).

Database SQLite versi sebelumnya dimigrasikan otomatis ke skema relasional versi 3 saat aplikasi dibuka.

## Akun demo

- Pelanggan: `demo@email.com` / `password123`
- Tumbas Segar: `seller@marirasa.id` / `12345678`
- Lauk Marinasi: `seller.lauk@marirasa.id` / `12345678`
- Iwak Marinasi BJB: `seller.iwak@marirasa.id` / `12345678`
- Mamang Ikan BJB: `seller.mamang@marirasa.id` / `12345678`

Pendaftaran menyimpan akun ke database lokal. Kata sandi demo dan akun baru disimpan sebagai hash bersalt untuk kebutuhan prototipe lokal.

## Menjalankan aplikasi

Pastikan Flutter SDK tersedia, lalu jalankan:

```sh
flutter pub get
flutter run
```
