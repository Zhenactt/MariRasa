# Deskripsi Aplikasi MariRasa

## Ringkasan

MariRasa adalah prototipe marketplace makanan yang menghubungkan pelanggan dengan banyak toko makanan, khususnya penjual lauk dan produk marinasi. Aplikasi menyediakan dua mode dengan satu identitas akun: **Pelanggan** untuk mencari toko dan memesan, serta **Mitra** untuk mengelola toko, menu, dan pesanan. Data disimpan secara lokal pada perangkat atau browser yang menjalankan aplikasi.

Dokumen ini menjelaskan aplikasi berdasarkan implementasi saat ini. Kredensial di bawah adalah akun demo bawaan untuk instalasi/database bersih; akun tambahan yang dibuat pengguna tersimpan pada database lokal masing-masing.

## Fitur

### Akun dan akses

- Halaman sambutan, masuk, dan pendaftaran pelanggan.
- Pendaftaran mitra dengan nama pemilik, nama toko, email, nomor telepon, alamat toko, dan kata sandi.
- Satu akun dapat memiliki hak pelanggan dan mitra. Akun pelanggan dapat masuk ke mode mitra dengan kredensial yang sama; saat pertama kali masuk sebagai mitra, aplikasi menambahkan hak mitra dan membuat profil toko tertutup bila akun belum mempunyai toko.
- Akun mitra dapat menggunakan mode pelanggan dan kredensial yang sama.
- Keluar dari akun dan penyimpanan sesi/peran aktif secara lokal.
- Kata sandi tidak disimpan sebagai teks biasa; implementasi menyimpan salt dan hash SHA-256.

### Mode pelanggan

- Beranda dengan carousel promosi, informasi dompet/koin, pilihan kategori, dan konten produk/toko pilihan.
- Daftar banyak toko dan halaman detail toko yang menampilkan informasi toko serta produk.
- Pilihan urutan toko “Terdekat” dan “Populer”. Jarak, rating, dan sebagian materi promosi merupakan data contoh.
- Keranjang untuk satu toko aktif, pengubahan jumlah, catatan item, dan subtotal. Beralih ke toko lain akan mengosongkan keranjang sebelumnya.
- Checkout dengan alamat, pilihan metode pembayaran, ringkasan pesanan, serta ongkos kirim yang saat ini disetel gratis.
- Produk siap jual dan pre-order dalam keranjang dipisah menjadi pesanan berbeda agar pesanan siap jual dapat diproses lebih dahulu.
- Daftar pesanan aktif, tahapan/status pesanan, riwayat, penyelesaian pesanan, dan pemesanan ulang.
- Kotak masuk percakapan contoh dengan pencarian nama pengirim atau isi pesan.
- Profil pelanggan yang menampilkan identitas dan ringkasan dompet/koin.

### Mode mitra

- Beranda mitra menampilkan ringkasan penjualan/pesanan dan hingga lima pesanan terbaru dari toko yang sedang dipakai.
- Daftar pesanan dengan tab **Baru**, **Diproses**, **Siap Diambil**, dan **Selesai**; mitra dapat menerima, menolak, menandai siap diambil, dan menyelesaikan pesanan.
- Tambah, ubah, hapus, cari, dan saring menu; mitra dapat mengubah ketersediaan, stok, serta status pre-order.
- Perubahan menu mitra diterapkan ke katalog yang dilihat pelanggan.
- Laporan pendapatan, jumlah pesanan, rata-rata pesanan, grafik, dan item terlaris berdasarkan data pesanan lokal; periode yang tersedia mencakup hari ini, minggu ini, dan bulan ini.
- Pengelolaan informasi toko, status buka/tutup, kategori, deskripsi, alamat, telepon, sertifikasi halal, dan jam operasional.
- Beralih ke mode pelanggan dan keluar.

### Bagian yang masih berupa tampilan/prototipe

- Pemrosesan pesanan dan pengantaran disimulasikan. Pesanan siap jual dapat berpindah otomatis setelah kira-kira satu menit pada tahap tertentu; tidak ada layanan kurir sungguhan.
- Pemilihan metode pembayaran tidak terhubung ke payment gateway dan tidak melakukan transaksi/pemotongan saldo sungguhan. Ongkir saat ini gratis.
- Pencarian utama beranda, ikon notifikasi/favorit, pusat bantuan, syarat dan ketentuan, serta beberapa pilihan pengaturan akun masih berupa tampilan atau belum memiliki tindakan nyata.
- Layar pesan hanya menampilkan dan mencari pratinjau pesan contoh; belum ada percakapan dua arah atau pengiriman pesan langsung.
- Filter toko “Diskon” dan “Bintang 4+” tersedia di tampilan, tetapi repositori saat ini belum menerapkan penyaringan khusus untuk keduanya. Filter “Terdekat” dan “Populer” melakukan pengurutan lokal.
- Lokasi, jarak, rating, ulasan, banner, koin, dan sebagian data produk/toko adalah data contoh; belum ada peta, GPS, atau ulasan pelanggan yang dikelola pengguna.

## Teknologi dan susunan aplikasi

| Bagian | Teknologi/pustaka | Penggunaan |
|---|---|---|
| UI dan aplikasi | Flutter, Dart (batas SDK proyek `^3.13.2`) | Aplikasi lintas platform, layar, navigasi, dan komponen Material |
| Penyimpanan mobile | SQLite melalui `sqflite ^2.4.4+2` | Database relasional lokal pada Android/iOS, bernama `marirasa.db` |
| Penyimpanan web | `shared_preferences ^2.5.6` | Penyimpanan lokal browser; bukan database SQL relasional |
| Hash kata sandi | `crypto ^3.0.7` | Salt acak dan hash SHA-256 untuk prototipe autentikasi lokal |
| Jalur database | `path ^1.9.1` | Membentuk lokasi file database |
| Ikon | `cupertino_icons ^1.0.8` serta ikon Material bawaan Flutter | Ikon antarmuka |
| Aset visual | Berkas di `assets/images/` | Foto, ilustrasi, avatar, dan banner lokal |
| Pola kode | Model–View–Presenter (MVP) | Model memuat data, View berupa screen Flutter, Presenter menghubungkan aksi View ke repository |
| Lapisan data | `AuthRepository`, `CustomerRepository`, `SellerRepository`, `LocalDatabase` | Aturan autentikasi, alur pelanggan/mitra, dan penyimpanan lokal |

Pemisahan MVP diterapkan pada batas layar: screen tidak mengakses repository secara langsung. Aksi dan logika fitur diteruskan ke Presenter; Presenter membaca/menyimpan melalui repository dan mengirim hasil kembali lewat kontrak View. Model/DTO berada di folder `models`, terpisah dari repository. View tetap menangani hal khusus Flutter seperti menggambar widget, controller input, dialog, dan menjalankan navigasi yang diminta Presenter.

Repository menggunakan antarmuka baca/tulis data yang sama untuk platform berbeda. Pada mobile, adapter SQLite memetakan entitas yang dikenal ke tabel-tabel relasional dan menyediakan migrasi dari penyimpanan versi lama. Pada web, adapter memakai penyimpanan browser.

**Batas penyimpanan:** tidak ada server/API atau sinkronisasi lintas perangkat di proyek ini. Data hanya tersedia di instalasi/perangkat atau browser yang menyimpannya. Hash kata sandi berbasis SHA-256 ditujukan untuk prototipe lokal, bukan autentikasi produksi.

## Struktur database SQLite lengkap

Skema fisik di bawah berlaku untuk Android/iOS dan versi database **3**. `PK` berarti primary key, `FK` berarti foreign key, dan `NULL` berarti kolom boleh kosong. Nilai default ditulis setelah `DEFAULT`. Relasi foreign key diaktifkan saat database dibuka.

### Tabel dan kolom

| Tabel | Kolom lengkap |
|---|---|
| `users` | `id TEXT PK`; `name TEXT NOT NULL DEFAULT ''`; `email TEXT NOT NULL DEFAULT ''`; `phone TEXT NOT NULL DEFAULT ''`; `role TEXT NOT NULL DEFAULT 'customer'` (peran utama/kompatibilitas); `owner_name TEXT NOT NULL DEFAULT ''`; `password_salt TEXT NULL`; `password_hash TEXT NULL`; `sort_order INTEGER NOT NULL DEFAULT 0`; `is_placeholder INTEGER NOT NULL DEFAULT 0` |
| `user_sessions` | `singleton_id INTEGER PK CHECK(singleton_id = 1)`; `user_id TEXT NOT NULL FK → users.id ON DELETE CASCADE`; `active_role TEXT NOT NULL DEFAULT 'customer'` |
| `user_roles` | `user_id TEXT NOT NULL FK → users.id ON DELETE CASCADE`; `role TEXT NOT NULL`; PK gabungan (`user_id`, `role`) |
| `categories` | `id INTEGER PK AUTOINCREMENT`; `kind TEXT NOT NULL`; `name TEXT NOT NULL`; UNIQUE (`kind`, `name`) |
| `stores` | `id TEXT PK`; `seller_id TEXT NULL UNIQUE FK → users.id ON DELETE SET NULL` (maksimal satu toko per pemilik); `name TEXT NOT NULL DEFAULT ''`; `category_id INTEGER NULL FK → categories.id ON DELETE SET NULL`; `description TEXT NOT NULL DEFAULT ''`; `address TEXT NOT NULL DEFAULT ''`; `phone TEXT NOT NULL DEFAULT ''`; `email TEXT NOT NULL DEFAULT ''`; `is_halal_certified INTEGER NOT NULL DEFAULT 1`; `is_open INTEGER NOT NULL DEFAULT 1`; `rating REAL NOT NULL DEFAULT 0`; `reviews_count INTEGER NOT NULL DEFAULT 0`; `distance_km REAL NOT NULL DEFAULT 0`; `delivery_time_minutes INTEGER NOT NULL DEFAULT 15`; `image_path TEXT NOT NULL DEFAULT ''`; `sort_order INTEGER NOT NULL DEFAULT 0` |
| `store_hours` | `store_id TEXT NOT NULL FK → stores.id ON DELETE CASCADE`; `label TEXT NOT NULL`; `value TEXT NOT NULL`; `position INTEGER NOT NULL DEFAULT 0`; PK gabungan (`store_id`, `label`) |
| `store_tags` | `store_id TEXT NOT NULL FK → stores.id ON DELETE CASCADE`; `tag TEXT NOT NULL`; `position INTEGER NOT NULL DEFAULT 0`; PK gabungan (`store_id`, `tag`) |
| `products` | `id TEXT PK`; `store_id TEXT NOT NULL FK → stores.id ON DELETE CASCADE`; `menu_id TEXT NULL`; `category_id INTEGER NULL FK → categories.id ON DELETE SET NULL`; `name TEXT NOT NULL DEFAULT ''`; `description TEXT NOT NULL DEFAULT ''`; `price REAL NOT NULL DEFAULT 0`; `original_price REAL NULL`; `image_path TEXT NOT NULL DEFAULT ''`; `discount_tag TEXT NULL`; `is_available INTEGER NOT NULL DEFAULT 1`; `is_preorder INTEGER NOT NULL DEFAULT 0`; `stock INTEGER NOT NULL DEFAULT 0`; `preorder_eta TEXT NOT NULL DEFAULT '1-2 hari'`; `is_favorite INTEGER NOT NULL DEFAULT 0`; `sort_order INTEGER NOT NULL DEFAULT 0`; UNIQUE (`store_id`, `menu_id`) |
| `seller_registrations` | `seller_id TEXT PK FK → users.id ON DELETE CASCADE`; `address TEXT NOT NULL DEFAULT ''`; `owner_name TEXT NOT NULL DEFAULT ''` |
| `orders` | `id TEXT PK`; `customer_id TEXT NULL FK → users.id ON DELETE SET NULL`; `store_id TEXT NOT NULL FK → stores.id ON DELETE RESTRICT`; `customer_bucket TEXT NOT NULL DEFAULT 'none'`; `customer_status TEXT NULL`; `seller_status TEXT NULL`; `order_time TEXT NOT NULL DEFAULT ''`; `order_type TEXT NOT NULL DEFAULT ''`; `items_summary TEXT NOT NULL DEFAULT ''`; `total_price REAL NOT NULL DEFAULT 0`; `delivery_fee REAL NOT NULL DEFAULT 0`; `payment_method TEXT NOT NULL DEFAULT ''`; `delivery_address TEXT NOT NULL DEFAULT ''`; `created_at TEXT NOT NULL DEFAULT ''`; `estimated_minutes INTEGER NOT NULL DEFAULT 15`; `is_completed INTEGER NOT NULL DEFAULT 0`; `is_preorder INTEGER NOT NULL DEFAULT 0`; `store_name_snapshot TEXT NOT NULL DEFAULT ''`; `store_image_snapshot TEXT NOT NULL DEFAULT ''`; `customer_name_snapshot TEXT NOT NULL DEFAULT ''` |
| `order_items` | `id INTEGER PK AUTOINCREMENT`; `order_id TEXT NOT NULL FK → orders.id ON DELETE CASCADE`; `product_id TEXT NULL FK → products.id ON DELETE SET NULL`; `product_name TEXT NOT NULL DEFAULT ''`; `product_subtitle TEXT NOT NULL DEFAULT ''`; `unit_price REAL NOT NULL DEFAULT 0`; `original_price REAL NULL`; `image_path TEXT NOT NULL DEFAULT ''`; `discount_tag TEXT NULL`; `product_available INTEGER NOT NULL DEFAULT 1`; `is_preorder INTEGER NOT NULL DEFAULT 0`; `stock INTEGER NOT NULL DEFAULT 0`; `preorder_eta TEXT NOT NULL DEFAULT '1-2 hari'`; `quantity INTEGER NOT NULL DEFAULT 1`; `notes TEXT NOT NULL DEFAULT ''`; `size_text TEXT NOT NULL DEFAULT '1 box'`; `position INTEGER NOT NULL DEFAULT 0` |
| `carts` | `customer_id TEXT PK FK → users.id ON DELETE CASCADE`; `store_id TEXT NULL FK → stores.id ON DELETE SET NULL` |
| `cart_items` | `id INTEGER PK AUTOINCREMENT`; `customer_id TEXT NOT NULL FK → carts.customer_id ON DELETE CASCADE`; `product_id TEXT NULL FK → products.id ON DELETE SET NULL`; `quantity INTEGER NOT NULL DEFAULT 1`; `notes TEXT NOT NULL DEFAULT ''`; `position INTEGER NOT NULL DEFAULT 0`; UNIQUE (`customer_id`, `product_id`) |
| `chat_messages` | `id TEXT NOT NULL`; `customer_id TEXT NOT NULL FK → users.id ON DELETE CASCADE`; `sender TEXT NOT NULL DEFAULT ''`; `message TEXT NOT NULL DEFAULT ''`; `time_label TEXT NOT NULL DEFAULT ''`; `avatar_path TEXT NOT NULL DEFAULT ''`; `is_read INTEGER NOT NULL DEFAULT 1`; `is_merchant INTEGER NOT NULL DEFAULT 0`; `is_courier INTEGER NOT NULL DEFAULT 0`; `is_promo INTEGER NOT NULL DEFAULT 0`; `position INTEGER NOT NULL DEFAULT 0`; PK gabungan (`customer_id`, `id`) |
| `wallets` | `customer_id TEXT PK FK → users.id ON DELETE CASCADE`; `balance REAL NOT NULL DEFAULT 0`; `coins INTEGER NOT NULL DEFAULT 0`; `vouchers_count INTEGER NOT NULL DEFAULT 0` |
| `normalized_groups` | `data_key TEXT PK`; penanda internal untuk membedakan grup data kosong yang memang sudah disimpan dari grup yang belum pernah dibuat |
| `app_data` | `key TEXT PK`; `value TEXT NOT NULL`; `updated_at INTEGER NOT NULL`; fallback kompatibilitas untuk key lama atau data non-entitas yang belum dipetakan |

Indeks unik pada `stores.seller_id` membatasi satu toko untuk setiap pemilik. Indeks lain dibuat pada `products.store_id`, `orders(customer_id, customer_bucket)`, `orders.store_id`, `order_items(order_id, position)`, dan `chat_messages(customer_id, position)`.

### Relasi

```text
users 1 ── N user_roles
users 1 ── 0..1 user_sessions
users 1 ── 0..1 stores ── 1 categories (kategori toko, opsional)
users 1 ── 0..1 seller_registrations
stores 1 ── N store_hours
stores 1 ── N store_tags
stores 1 ── N products ── 0..1 categories (kategori produk, opsional)
users 1 ── N orders ── N:1 stores
orders 1 ── N order_items ── 0..1 products
users 1 ── 0..1 carts ── N cart_items ── 0..1 products
stores 1 ── N carts (toko pada keranjang bersifat opsional)
users 1 ── N chat_messages
users 1 ── 0..1 wallets
```

`user_roles` memungkinkan satu identitas mempunyai dua peran. Sesi hanya menyimpan satu mode aktif pada satu waktu. Setiap akun dapat mengelola maksimal satu toko melalui `stores.seller_id`; produk, jam, tag, dan pesanan mengacu pada toko tersebut. `order_items` menyimpan nama, harga, dan informasi produk sebagai snapshot transaksi supaya rincian historis tetap terbaca ketika katalog berubah. `customer_status` dan `seller_status` mendukung status yang ditampilkan pada dua sisi pesanan.

### Siklus hidup dan migrasi

Database mobile dibuat otomatis sebagai `marirasa.db`. Migrasi versi lama memindahkan data yang dikenali dari penyimpanan key/value ke tabel relasional; migrasi versi 3 memisahkan hak akses ke `user_roles` dan peran sesi ke `user_sessions`, sedangkan versi 4 membatasi setiap pemilik pada satu toko. Penghapusan akun/toko mengikuti aturan `ON DELETE` yang tercantum pada kolom terkait. Data fallback yang tidak dikenali tetap dapat disimpan di `app_data`.

## Akun demo dan kredensial

Berikut akun demo yang ditanam oleh kode aplikasi pada database baru. Kolom telepon juga dapat dipakai sebagai ID masuk karena pencarian akun menerima email atau nomor telepon.

| Nama akun/toko | Email untuk masuk | Telepon alternatif | Kata sandi demo | Akses awal |
|---|---|---|---|---|
| Andi Ulin (pelanggan) | `demo@email.com` | `081234567890` | `password123` | Pelanggan; dapat masuk ke mode mitra dengan kata sandi yang sama |
| Tumbas Segar | `seller@marirasa.id` | `081987654321` | `12345678` | Pelanggan dan mitra |
| Lauk Marinasi | `seller.lauk@marirasa.id` | `081234567802` | `12345678` | Pelanggan dan mitra |
| Iwak Marinasi BJB | `seller.iwak@marirasa.id` | `081234567803` | `12345678` | Pelanggan dan mitra |
| Mamang Ikan BJB | `seller.mamang@marirasa.id` | `081234567804` | `12345678` | Pelanggan dan mitra |

Daftar ini adalah kredensial demo yang disediakan source code, bukan inventaris akun dari semua instalasi aktif. Akun yang didaftarkan pengguna dibuat secara dinamis pada penyimpanan lokal dan tidak dapat disebutkan dari source code. Database menyimpan hash dan salt, bukan kata sandi asli; kata sandi akun buatan pengguna tidak bisa dipulihkan dengan membaca tabel. Seed demo hanya ditambahkan bila ID/email tersebut belum ada, jadi perubahan kata sandi atau isi database lokal yang sudah dipakai dapat membuat kredensial demo berbeda dari tabel di atas.

## Alur aplikasi

### Alur pelanggan

1. Aplikasi membuka database lokal dan memuat repositori, lalu menampilkan halaman sambutan.
2. Pengguna masuk atau mendaftar sebagai pelanggan.
3. Beranda menampilkan promosi, dompet, kategori, dan pilihan toko/menu.
4. Pengguna membuka daftar toko, memilih toko, melihat produk, lalu menambahkan produk dan catatan ke keranjang.
5. Pengguna mengisi alamat dan metode pembayaran pada checkout. Jika keranjang berisi produk siap jual dan pre-order, sistem membuat dua pesanan terpisah.
6. Pesanan disimpan pada sisi pelanggan dan diteruskan ke data pesanan mitra pemilik toko.
7. Pelanggan melihat status aktif; setelah pesanan selesai, pesanan berpindah ke riwayat. Pelanggan dapat memesan ulang dari riwayat.

### Alur mitra

1. Mitra mendaftar atau masuk dengan akun yang sudah ada. Akun pelanggan yang sah dapat menggunakan kredensial yang sama untuk memasuki mode mitra.
2. Jika belum mempunyai toko, aplikasi membuat profil toko awal tertutup agar dapat dilengkapi sebelum dibuka.
3. Mitra mengelola informasi toko, jam operasional, status buka/tutup, dan menu.
4. Saat pelanggan membuat pesanan dari toko tersebut, pesanan masuk ke daftar mitra yang sesuai.
5. Mitra menerima atau menolak pesanan, lalu memperbarui status persiapan. Pembaruan status ditampilkan pada pesanan pelanggan.
6. Ringkasan beranda dan laporan menghitung data pesanan yang tersimpan lokal untuk toko aktif.
7. Mitra dapat berpindah ke mode pelanggan atau keluar dari akun.

## Konsep MVP pada MariRasa

**MVP (Minimum Viable Product)** adalah versi paling sederhana dari produk yang cukup lengkap untuk menunjukkan nilai utama dan menguji apakah alur inti dibutuhkan pengguna. MVP MariRasa berfokus pada satu proposisi utama: pelanggan dapat menemukan toko dan membuat pesanan, sementara mitra dapat mengelola menu dan memproses pesanan.

Irisan fitur yang membentuk MVP saat ini adalah:

1. Identitas pengguna dengan mode pelanggan dan mitra.
2. Katalog yang mendukung banyak toko dengan produk yang terhubung ke pemilik toko.
3. Keranjang dan checkout yang membuat pesanan lokal.
4. Daftar pesanan mitra dan perubahan status yang tersinkron ke tampilan pelanggan pada perangkat yang sama.
5. Pengelolaan menu dan profil toko yang tersimpan secara lokal.

Hal ini cukup untuk mendemonstrasikan proses marketplace dari pencarian sampai pemenuhan pesanan tanpa terlebih dahulu membangun infrastruktur produksi. Untuk menjadi layanan produksi, tahap berikutnya umumnya memerlukan backend dan sinkronisasi lintas perangkat, autentikasi yang dikelola server, pembayaran nyata, layanan peta/lokasi dan kurir, notifikasi, pengiriman chat, serta validasi transaksi dan hak akses di server.

Istilah MVP juga digunakan di kode untuk pola **Model–View–Presenter**: screen Flutter menjadi View, class model menyimpan struktur data, dan class presenter menangani aksi serta memanggil repository. Ini adalah susunan kode yang terpisah dari arti MVP sebagai Minimum Viable Product.

## Berkas terkait

- [Skema database terpisah](DATABASE_SCHEMA.md)
- [README proyek](README.md)
- [Kode inisialisasi aplikasi](lib/main.dart)
- [Database SQLite dan migrasi](lib/data/local_database_backend_io.dart)
- [Repository autentikasi](lib/data/auth_repository.dart)
