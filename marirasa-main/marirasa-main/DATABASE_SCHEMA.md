# Struktur Database MariRasa

## Tabel SQLite

Versi mobile memakai SQLite `marirasa.db` dengan tabel relasional berikut:

| Tabel | Kolom inti | Fungsi |
|---|---|---|
| `users` | `id` PK, nama, email, telepon, hash kata sandi | Identitas akun bersama pelanggan dan mitra |
| `user_roles` | (`user_id`, `role`) PK, `user_id` FK → `users.id` | Hak akses pelanggan dan mitra; satu akun dapat memiliki keduanya |
| `user_sessions` | `user_id` FK → `users.id`, `active_role` | Satu sesi aktif beserta mode yang sedang dipakai |
| `categories` | `id` PK, `kind`, `name` unik per jenis | Kategori toko dan produk |
| `stores` | `id` PK, `seller_id` FK → `users.id`, kategori FK, profil, alamat, status, lokasi | Data utama toko |
| `store_hours` | (`store_id`, `label`) PK, jam buka | Jam operasional toko dalam baris terpisah |
| `store_tags` | (`store_id`, `tag`) PK | Tag toko dalam baris terpisah |
| `products` | `id` PK, `store_id` FK → `stores.id`, `category_id` FK, menu, harga, stok | Produk/menu milik masing-masing toko |
| `seller_registrations` | `seller_id` PK/FK, alamat daftar, nama pemilik | Detail pendaftaran mitra |
| `orders` | `id` PK, `customer_id` FK, `store_id` FK, `customer_status`, `seller_status`, total, alamat, pembayaran | Satu pesanan bersama untuk sisi pelanggan dan mitra |
| `order_items` | `id` PK, `order_id` FK, `product_id` FK opsional, nama/harga snapshot, jumlah | Rincian item setiap pesanan |
| `carts` | `customer_id` PK/FK, `store_id` FK | Keranjang pelanggan untuk satu toko aktif |
| `cart_items` | `id` PK, `customer_id` FK, `product_id` FK, jumlah, catatan | Item pada keranjang |
| `chat_messages` | (`customer_id`, `id`) PK, `customer_id` FK, pengirim, isi, waktu | Pesan pelanggan |
| `wallets` | `customer_id` PK/FK, saldo, koin, voucher | Saldo pelanggan |

Tabel pendukung `normalized_groups` menandai grup data kosong yang memang sudah disimpan. `app_data` hanya menjadi fallback untuk key lama atau data yang bukan entitas bisnis; akun, toko, produk, pesanan, keranjang, chat, dan saldo tidak lagi disimpan sebagai satu JSON besar.

Profil mitra menjadi kolom di `stores`, sedangkan menu mitra memakai baris yang sama di `products`. Dengan begitu, perubahan menu langsung menjadi katalog toko tanpa menyimpan salinan produk kedua.

## Relasi

```text
users 1 ─── N stores
stores 1 ─── N products
users 1 ─── N orders
stores 1 ─── N orders
orders 1 ─── N order_items
products 1 ─── N order_items
users 1 ─── 1 carts ─── N cart_items
products 1 ─── N cart_items
users 1 ─── N chat_messages
users 1 ─── 1 wallets
stores 1 ─── N store_hours
stores 1 ─── N store_tags
```

`order_items` menyimpan snapshot nama dan harga saat transaksi, supaya riwayat tetap benar bila nama atau harga produk berubah. Kata sandi tetap berupa hash bersalt, bukan teks asli.

## Migrasi dan platform

SQLite versi lama menyimpan grup JSON di `app_data`. Saat database dibuka, migrasi versi 2 memindahkan data yang dikenali ke tabel relasional; versi 3 memisahkan hak akses ke `user_roles` dan menyimpan mode aktif pada sesi. Migrasi mempertahankan akun lama, memberi akses pelanggan pada akun mitra lama, dan mempertahankan key non-entitas sebagai fallback. Data toko, produk, menu, dan pesanan yang lama diberi relasi toko berdasarkan ID lama.

Build web tetap memakai penyimpanan lokal browser melalui `shared_preferences`; skema tabel relasional ini berlaku untuk SQLite pada Android/iOS. Sinkronisasi lintas perangkat belum tersedia.
