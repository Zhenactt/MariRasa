# MariRasa Admin Panel & Backend API (Laravel 12 + Filament 5)

Backend terpusat, Panel Admin **Laravel Filament**, dan **REST API Gateway** untuk ekosistem **MariRasa** (Pembeli, Mitra Dapur, Driver, dan Admin) yang diselaraskan dengan **High Level Architecture** MariRasa.

## 1. Keselarasan dengan High Level Architecture

| Lapisan Arsitektur | Implementasi di Proyek Ini |
|---|---|
| **User Roles (RBAC 4 Peran)** | `admin`, `seller` (Mitra Dapur), `driver`, `customer` (Pembeli) melalui tabel `users` + `user_roles` serta Sanctum token `abilities` (`customer`, `seller`, `driver`) dan `FilamentUser::canAccessPanel()`. |
| **Backend App (Laravel PHP)** | **Laravel Filament v5** (`/admin`) + **REST API Gateway** (`/api/*`) + `OrderFlow` service (split Ready/PO + atomic lock). |
| **Data Layer (MySQL)** | MySQL (`utf8mb4` / `utf8mb4_unicode_ci`) dengan transaksi atomik `DB::transaction()` + `lockForUpdate()` pada `config/database.php` dan dukungan Wasmer Managed MySQL (`capabilities.database.engine: mysql`). |
| **Media & KYC Storage** | Penyimpanan dokumen KTP, SIM, dan bukti pengantaran di `storage/app/public` (`php artisan storage:link`). |
| **External Services** | Webhook Payment Gateway (`POST /api/payments/webhook` dengan verifikasi HMAC-SHA256), endpoint GPS Tracking (`POST /api/driver/location`), dan registrasi FCM token (`POST /api/auth/fcm-token`). |

## 2. Cara Menjalankan

```powershell
cd C:\Users\USER\RPL\admin_marirasa
php artisan serve
```

Buka Panel Admin Filament di:
- **URL**: `http://127.0.0.1:8000/admin`

### Akun Demo Bawaan (Seeder)

| Peran | Email | Kata Sandi | Keterangan |
|---|---|---|---|
| **Admin** | `admin@marirasa.id` | `password123` | Akses penuh Panel Filament (`/admin`) |
| **Pembeli** | `demo@email.com` | `password123` | Andi Ulin (saldo Rp150.000) |
| **Mitra Dapur** | `seller@marirasa.id` | `12345678` | Tumbas Segar (+ 3 mitra lain: `seller.lauk@`, `seller.iwak@`, `seller.mamang@marirasa.id`) |
| **Driver (Verified)** | `driver@marirasa.id` | `12345678` | Ahmad Kurir (Honda Vario 125 • DA 4892 BB) |
| **Driver (Pending KYC)** | `rahmat.driver@marirasa.id` | `12345678` | Menunggu verifikasi KYC di Panel Admin |

## 3. Menghubungkan Aplikasi Flutter (`ui_marirasa`)

Aplikasi Flutter terbaru di `D:\User\USER\Download\ui_marirasa\ui_marirasa` telah dilengkapi `lib/data/api_client.dart` (Sanctum Bearer Token + fallback otomatis ke Local Cache SQLite/Web saat offline).

Jalankan Flutter dengan mengarahkan ke server Laravel lokal:
```powershell
# Android Emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api

# Windows / Desktop / Perangkat fisik (ganti IP LAN PC)
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api
```

## 4. Ringkasan Endpoint REST API (`/api`)

- **Auth & RBAC**: `POST /auth/login`, `POST /auth/register`, `GET /auth/me`, `POST /auth/logout`, `POST /auth/fcm-token`
- **Catalog & PO**: `GET /stores`, `GET /stores/{id}`, `GET /products`, `GET /products/{id}`
- **Order (Pembeli)**: `GET /orders`, `POST /orders` (otomatis split Ready/PO), `POST /orders/{orderNumber}/review`
- **Mitra Dapur**: `GET /seller/dashboard`, `GET /seller/orders`, `POST /seller/orders/{orderNumber}/status`, `GET|POST /seller/menus`, `PUT|DELETE /seller/menus/{id}`, `PUT /seller/store`, `GET /seller/reports`
- **Driver Dispatch & GPS**: `GET|PUT /driver/profile`, `POST /driver/online`, `POST /driver/location`, `GET /driver/dashboard`, `GET /driver/deliveries`, `POST /driver/deliveries/{orderNumber}/{accept|pickup|release|complete}`, `GET /driver/earnings`, `GET|POST /driver/payouts`
- **Chat & Webhook**: `GET|POST /orders/{orderNumber}/chat`, `POST /payments/webhook`

## 5. Menjalankan & Deploy di Wasmer

Proyek ini sudah dikonfigurasi untuk berjalan di runtime WebAssembly **Wasmer** (`wasmer.toml`, `app.yaml`, `.wasmerignore`, `wasmer/php.ini`, dan `wasmer/router.php`).

### Prasyarat
- [Wasmer CLI](https://docs.wasmer.io/install) terpasang di mesin lokal/CI.
- Dependensi PHP & aset Filament siap (disarankan untuk produksi):
  ```bash
  composer install --no-dev --optimize-autoloader
  php artisan filament:assets
  ```
  > Jangan jalankan `php artisan config:cache` sebelum upload/deploy karena path lokal akan di-cache, sedangkan di Wasmer aplikasi di-mount pada `/app`.

### Uji Lokal dengan Wasmer
```bash
wasmer run . --net
```
Lalu akses:
- Halaman utama: `http://localhost:8080/`
- Panel Admin Filament: `http://localhost:8080/admin`
- REST API: `http://localhost:8080/api/...`

### Deploy ke Wasmer Edge
1. Ubah `owner` (dan `APP_URL` jika perlu) di `app.yaml` sesuai username/namespace Wasmer Anda.
2. Login dan deploy ke Wasmer Edge:
   ```bash
   wasmer login
   wasmer deploy
   ```
3. Atur secret produksi yang sensitif lewat Wasmer CLI (tidak disimpan di `app.yaml`):
   ```bash
   wasmer app secrets create APP_KEY "base64:..."
   wasmer app secrets create PAYMENT_WEBHOOK_SECRET "secret_webhook_anda"
   ```

### Catatan Penyimpanan & Database di Wasmer Edge
- **Wasmer Managed MySQL**: `app.yaml` mengaktifkan `capabilities.database.engine: mysql` dengan `DB_CONNECTION="mysql"`. Saat container boot, `bootstrap/wasmer.php` menyinkronkan variabel lingkungan database Wasmer (`DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USERNAME`, `DB_PASSWORD`) dan `AppServiceProvider` menjalankan `migrate --force --seed` otomatis satu kali jika tabel `users` belum ada.
- **Persistent Volume (`/app/storage`)**: `app.yaml` me-mount volume `storage` ke `/app/storage` untuk menyimpan file upload (`storage/app/public` disajikan langsung oleh `wasmer/router.php` pada URL `/storage/...` tanpa perlu symlink). Saat pertama kali berjalan pada volume kosong, `bootstrap/wasmer.php` otomatis membuat subdirektori `storage/`.
